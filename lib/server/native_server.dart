import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'access.dart';

abstract interface class ShareServer {
  Future<void> start(String directory, int port, Access access);
  Future<void> stop();
}

enum StartFailure implements Exception { folder, port, unavailable }

typedef _Start =
    Void Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Int>);
typedef _StartDart =
    void Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Int>);

class NativeServer implements ShareServer {
  NativeServer({String? libraryPath})
    : _path =
          libraryPath ??
          (Platform.isMacOS
              ? '@executable_path/../Frameworks/libserver.dylib'
              : 'libserver.dll');

  final String _path;

  @override
  Future<void> start(String directory, int port, Access access) =>
      Isolate.run(() async {
        if (!await Directory(directory).exists()) throw StartFailure.folder;
        final lib = DynamicLibrary.open(_path);
        final start = lib.lookupFunction<_Start, _StartDart>('StartServer');
        final stop = lib.lookupFunction<Void Function(), void Function()>(
          'StopServer',
        );

        // StartServer returns void. Reject a busy port before probing the
        // local Sharer endpoint so another listener can't look like a start.
        try {
          final socket = await ServerSocket.bind(InternetAddress.anyIPv4, port);
          await socket.close();
        } on SocketException {
          throw StartFailure.port;
        }

        using((arena) {
          final readOnly = arena<Int>()
            ..value = access.anonymous && access.anonymousReadOnly ? 1 : 0;
          start(
            port.toString().toNativeUtf8(allocator: arena),
            directory.toNativeUtf8(allocator: arena),
            access.usersJson.toNativeUtf8(allocator: arena),
            readOnly,
          );
        });

        final client = HttpClient()..findProxy = (_) => 'DIRECT';
        try {
          await _checkServer(
            client,
            port,
            access,
          ).timeout(const Duration(seconds: 3));
        } catch (_) {
          stop();
          throw StartFailure.unavailable;
        } finally {
          client.close(force: true);
        }
      });

  static Future<void> _checkServer(
    HttpClient client,
    int port,
    Access access,
  ) async {
    final request = await client.get('127.0.0.1', port, '/api/auth');
    request.followRedirects = false;
    final response = await request.close();
    final data = jsonDecode(await response.transform(utf8.decoder).join());
    if (response.statusCode != HttpStatus.ok ||
        data['ok'] != true ||
        data['useAuth'] != !access.anonymous ||
        (access.anonymous && data['readOnly'] != access.anonymousReadOnly)) {
      throw StartFailure.unavailable;
    }
  }

  @override
  Future<void> stop() => Isolate.run(() {
    DynamicLibrary.open(
      _path,
    ).lookupFunction<Void Function(), void Function()>('StopServer')();
  });
}
