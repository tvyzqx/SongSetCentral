/// The page that engraves notes, for the web view of the app: a web server on
/// this device that hands out `assets/verovio` and nothing else.
///
/// Its own instead of the one of `flutter_inappwebview`: that one waits forever
/// when its port is taken, and nobody notices when the system has closed the
/// socket while the app was in the background (iOS does). This one takes any
/// free port and is asked before every use.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

class NotesServer {
  NotesServer({Future<List<int>> Function(String asset)? read})
      : _read = read ?? _bundled;

  static final NotesServer shared = NotesServer();

  static Future<List<int>> _bundled(String asset) async =>
      Uint8List.sublistView(await rootBundle.load(asset));

  final Future<List<int>> Function(String asset) _read;

  HttpServer? _server;
  Future<Uri>? _asking;

  static final _file = RegExp(r'^/verovio/([a-z0-9-]+\.(?:html|js))$');

  /// The address of the page, from a server that has just answered.
  Future<Uri> page() =>
      _asking ??= _page().whenComplete(() => _asking = null);

  Future<Uri> _page() async {
    if (_server case final s?) {
      if (await _answers(s.port)) return _address(s.port);
      await close();
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        .timeout(const Duration(seconds: 3));
    server.listen(_serve, onError: (_) {}, onDone: () {
      if (identical(_server, server)) _server = null;
    });
    _server = server;
    return _address(server.port);
  }

  static Uri _address(int port) =>
      Uri.parse('http://localhost:$port/verovio/index.html');

  Future<bool> _answers(int port) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 800);
    try {
      final request = await client.get('127.0.0.1', port, '/ping');
      final response =
          await request.close().timeout(const Duration(milliseconds: 800));
      await response.drain<void>();
      return response.statusCode == HttpStatus.noContent;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      final path = request.uri.path;
      if (path == '/ping') {
        response.statusCode = HttpStatus.noContent;
      } else if (_file.firstMatch(path) case final m?) {
        final body = await _read('assets/verovio/${m[1]}');
        response.headers.contentType = path.endsWith('.js')
            ? ContentType('application', 'javascript', charset: 'utf-8')
            : ContentType.html;
        response.contentLength = body.length;
        response.add(body);
      } else {
        response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    } catch (_) {
      // The page went away while it was loading, or the file is missing: the
      // view sees that nothing comes and tries again.
      try {
        response.statusCode = HttpStatus.internalServerError;
      } catch (_) {}
      await response.close().catchError((_) => null);
    }
  }

  Future<void> close() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }
}
