// A local server that records what arrives and answers as a test says.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// One request as it arrived.
final class Seen {
  Seen(this.method, this.uri, this.headers, this.bytes);

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final Uint8List bytes;

  String get path => uri.path;
  String get text => utf8.decode(bytes, allowMalformed: true);
  Map<String, dynamic> get json => jsonDecode(text) as Map<String, dynamic>;
}

/// What to do with a request.
sealed class Reply {
  const Reply();
}

final class Answer extends Reply {
  const Answer(this.body, {this.status = 200, this.headers = const {}});

  /// Sends [data] as the API does: `{ data }`.
  Answer.data(Object? data, {this.status = 200, this.headers = const {}})
      : body = jsonEncode({'data': data});

  /// An error of the API.
  Answer.error(this.status, String code,
      {Map<String, Object?> details = const {}, this.headers = const {}})
      : body = jsonEncode({
          'statusCode': status,
          'message': 'Message for $code',
          'correlationId': 'corr-1',
          'details': {'code': code, 'nextStep': 'Next for $code', ...details},
        });

  final String body;
  final int status;
  final Map<String, String> headers;
}

/// The connection is cut before any answer.
final class Drop extends Reply {
  const Drop();
}

/// No answer. With [afterHeaders], the status arrives and the body never does.
final class Silence extends Reply {
  const Silence({this.afterHeaders = false});

  final bool afterHeaders;
}

final class Stub {
  Stub._(this._server);

  final HttpServer _server;
  final seen = <Seen>[];
  FutureOr<Reply> Function(Seen request) handle =
      (_) => const Answer('{"data":{}}');

  String get url => 'http://127.0.0.1:${_server.port}';

  static Future<Stub> start() async {
    final stub = Stub._(await HttpServer.bind('127.0.0.1', 0));
    stub._server.listen(stub._serve);
    return stub;
  }

  Future<void> close() => _server.close(force: true);

  Future<void> _serve(HttpRequest request) async {
    final headers = <String, String>{};
    request.headers.forEach((name, values) => headers[name] = values.join(','));
    final bytes = BytesBuilder();
    await request.forEach(bytes.add);
    final record =
        Seen(request.method, request.uri, headers, bytes.takeBytes());
    seen.add(record);
    final response = request.response;
    switch (await handle(record)) {
      case Answer(:final body, :final status, headers: final extra):
        response.statusCode = status;
        response.headers.contentType = ContentType.json;
        extra.forEach(response.headers.set);
        response.write(body);
        await response.close();
      case Drop():
        (await response.detachSocket(writeHeaders: false)).destroy();
      case Silence(:final afterHeaders):
        if (!afterHeaders) return;
        response.bufferOutput = false;
        response.contentLength = 100;
        response.write('{');
        await response.flush();
    }
  }
}
