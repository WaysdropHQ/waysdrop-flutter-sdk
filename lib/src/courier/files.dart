/// An image to upload: JPG, PNG, WebP or AVIF, up to 9 MB (9 × 1024 × 1024
/// bytes).
///
/// Say what you have: [CourierFile.bytes], [CourierFile.stream] or
/// [CourierFile.path]. A plain `String` is not taken, so a text that came from
/// someone else is never read as a path on your server by mistake.
///
/// The whole file is read into memory once, so a retry can send it again.
/// Reading stops past 9 MB: nothing is sent, and you get a `CourierError` with
/// the code `UPLOAD_TOO_LARGE`. The file's name is never sent.
sealed class CourierFile {
  const CourierFile._();

  /// The bytes of the image, such as a `Uint8List`.
  const factory CourierFile.bytes(List<int> bytes) = CourierFileBytes;

  /// A stream of the image's bytes. It is read once.
  const factory CourierFile.stream(Stream<List<int>> stream) =
      CourierFileStream;

  /// A file on this computer. Never build the path from text a user sent you.
  const factory CourierFile.path(String path) = CourierFilePath;
}

/// Made by [CourierFile.bytes].
final class CourierFileBytes extends CourierFile {
  /// Use [CourierFile.bytes].
  const CourierFileBytes(this.bytes) : super._();

  /// The image.
  final List<int> bytes;
}

/// Made by [CourierFile.stream].
final class CourierFileStream extends CourierFile {
  /// Use [CourierFile.stream].
  const CourierFileStream(this.stream) : super._();

  /// The image, read once.
  final Stream<List<int>> stream;
}

/// Made by [CourierFile.path].
final class CourierFilePath extends CourierFile {
  /// Use [CourierFile.path].
  const CourierFilePath(this.path) : super._();

  /// Where the image is on this computer.
  final String path;
}
