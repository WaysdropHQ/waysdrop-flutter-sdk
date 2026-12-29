/// `client.uploadImages`: photos of packages (`POST /file/bulk-upload`).
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'courier/http.dart' show newUuid;
import 'platform_web.dart' if (dart.library.io) 'platform_io.dart';

/// An image to upload: JPG, PNG, WebP, GIF or AVIF, up to 9 MB
/// (9 × 1024 × 1024 bytes).
///
/// Say what you have: [ImageFile.bytes], [ImageFile.stream] or
/// [ImageFile.path]. A plain `String` is not taken, so a text that came from
/// someone else is never read as a path on your server by mistake. The file's
/// name is never sent.
sealed class ImageFile {
  const ImageFile._();

  /// The bytes of the image, such as a `Uint8List`.
  const factory ImageFile.bytes(List<int> bytes) = ImageFileBytes;

  /// A stream of the image's bytes. It is read once.
  const factory ImageFile.stream(Stream<List<int>> stream) = ImageFileStream;

  /// A file on this computer (not in a web page). Never build the path from
  /// text a user sent you.
  const factory ImageFile.path(String path) = ImageFilePath;
}

/// Made by [ImageFile.bytes].
final class ImageFileBytes extends ImageFile {
  /// Use [ImageFile.bytes].
  const ImageFileBytes(this.bytes) : super._();

  /// The image.
  final List<int> bytes;
}

/// Made by [ImageFile.stream].
final class ImageFileStream extends ImageFile {
  /// Use [ImageFile.stream].
  const ImageFileStream(this.stream) : super._();

  /// The image, read once.
  final Stream<List<int>> stream;
}

/// Made by [ImageFile.path].
final class ImageFilePath extends ImageFile {
  /// Use [ImageFile.path].
  const ImageFilePath(this.path) : super._();

  /// Where the image is on this computer.
  final String path;
}

/// One uploaded image: its [url], or its [error] when this one could not be
/// saved (send that one again).
class UploadedImage {
  const UploadedImage({this.url, this.error});

  final String? url;

  /// `UPLOAD_FAILED` (open).
  final String? error;

  /// From a text (the address) or `{ "error": ... }`.
  factory UploadedImage.fromJson(Object? json) => switch (json) {
        final String url => UploadedImage(url: url),
        {'error': final String error} => UploadedImage(error: error),
        _ => throw const FormatException('Expected an address or an error'),
      };
}

class UploadImagesResponse {
  const UploadImagesResponse({required this.urls});

  /// One entry per image, in the order you sent them.
  final List<UploadedImage> urls;

  factory UploadImagesResponse.fromJson(Map<String, dynamic> json) =>
      UploadImagesResponse(
        urls: (json['urls'] as List)
            .map(UploadedImage.fromJson)
            .toList(growable: false),
      );
}

const _maxImages = 7;
const _maxBytes = 9 * 1024 * 1024;

/// The server reads no further than this for the file's own type.
const _headerBytes = 4096;

const _avif = {'avif', 'avis'};
const _heic = {'heic', 'heix', 'hevc', 'hevx', 'heim', 'heis', 'mif1', 'msf1'};

enum _Kind { accepted, heic, other }

/// What the first bytes say the file is, by the server's own rules; its name
/// and stated type are never looked at. O(1): at most 4 KiB are looked at.
_Kind _kindOf(Uint8List image) {
  final header =
      Uint8List.sublistView(image, 0, min(image.length, _headerBytes));
  String text(int from, int to) => latin1.decode(Uint8List.sublistView(
      header, min(from, header.length), min(to, header.length)));
  if (text(0, 3) == '\xff\xd8\xff') return _Kind.accepted; // JPG
  if (text(0, 8) == '\x89PNG\r\n\x1a\n') return _Kind.accepted;
  if (text(0, 6) == 'GIF87a' || text(0, 6) == 'GIF89a') return _Kind.accepted;
  if (text(0, 4) == 'RIFF' && text(8, 12) == 'WEBP') return _Kind.accepted;
  if (header.length < 16 || text(4, 8) != 'ftyp') return _Kind.other;

  // AVIF and HEIC share one container. It names its brand at 8, and the ones it
  // is compatible with from 16 to the end of the first box.
  final brand = text(8, 12);
  if (_avif.contains(brand)) return _Kind.accepted;
  if (!_heic.contains(brand)) return _Kind.other;
  if (brand == 'mif1' || brand == 'msf1') {
    final boxSize = ByteData.sublistView(header).getUint32(0);
    final end = min(header.length, max(boxSize, 16));
    for (var at = 16; at + 4 <= end; at += 4) {
      if (_avif.contains(text(at, at + 4))) return _Kind.accepted;
    }
  }
  return _Kind.heic;
}

/// The whole file in memory. Null past 9 MB, where it stops reading, so an
/// endless stream can't fill the memory. O(bytes).
Future<Uint8List?> _read(ImageFile file) async {
  final stream = switch (file) {
    ImageFileBytes(:final bytes) => Stream.value(bytes),
    ImageFileStream(:final stream) => stream,
    ImageFilePath(:final path) => openPath(path),
  };
  final read = BytesBuilder();
  await for (final chunk in stream) {
    if (read.length + chunk.length > _maxBytes) return null;
    read.add(chunk);
  }
  return read.takeBytes();
}

/// The form of an upload, checked against what the API takes. An
/// [ArgumentError] means nothing was sent. The files go without their names,
/// which can say something about a person. O(bytes).
Future<({String contentType, Uint8List bytes})> imagesForm(
    List<ImageFile> files) async {
  if (files.isEmpty || files.length > _maxImages) {
    throw ArgumentError(
        'files must be a list of 1 to $_maxImages images. Nothing was sent.');
  }
  final boundary = 'waysdrop-${newUuid()}';
  final form = BytesBuilder();
  void add(String part) => form.add(ascii.encode(part));
  for (final (index, file) in files.indexed) {
    Never refuse(String why) =>
        throw ArgumentError('Image ${index + 1} $why Nothing was sent.');
    final image = await _read(file) ?? refuse('is over 9 MB. Make it smaller.');
    switch (_kindOf(image)) {
      case _Kind.heic:
        refuse(
            'is a HEIC photo (the iPhone format). Turn it into a JPG or PNG.');
      case _Kind.other:
        refuse('is not a JPG, PNG, WebP, GIF or AVIF image.');
      case _Kind.accepted:
        add('--$boundary\r\n'
            'Content-Disposition: form-data; name="files"; filename="image"\r\n'
            'Content-Type: application/octet-stream\r\n\r\n');
        form.add(image);
        add('\r\n');
    }
  }
  add('--$boundary--\r\n');
  return (
    contentType: 'multipart/form-data; boundary=$boundary',
    bytes: form.takeBytes(),
  );
}
