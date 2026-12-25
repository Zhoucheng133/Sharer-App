import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'access.dart';

// Values are also the service bits accepted by StartServices.
enum Services {
  web(1),
  dav(2),
  both(3);

  const Services(this.mask);
  final int mask;
  bool get hasWeb => this != dav;
  bool get hasDav => this != web;

  // StartServices accepts the root path flag only in WebDAV-only mode.
  int startMask(bool davAtRoot) => this == dav && davAtRoot ? mask | 4 : mask;
}

abstract interface class ShareServer {
  Future<void> start(
    String directory,
    int port,
    Access access, {
    Services services = Services.web,
    bool davAtRoot = false,
  });
  Future<void> stop();
}

enum StartFailure implements Exception { folder, port, unavailable }

typedef _Start =
    Int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Int, Int);
typedef _StartDart =
    int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int, int);

class NativeServer implements ShareServer {
  NativeServer({String? libraryPath})
    : _path =
          libraryPath ??
          (Platform.isMacOS
              ? '@executable_path/../Frameworks/libserver.dylib'
              : 'libserver.dll');

  final String _path;

  @override
  Future<void> start(
    String directory,
    int port,
    Access access, {
    Services services = Services.web,
    bool davAtRoot = false,
  }) => Isolate.run(() async {
    // A dual-stack listener can bind while the advertised IPv4 port is busy.
    try {
      final probe = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      await probe.close();
    } on SocketException {
      throw StartFailure.port;
    }
    final lib = DynamicLibrary.open(_path);
    final start = lib.lookupFunction<_Start, _StartDart>('StartServices');
    // The native call binds the selected port before reporting success.
    final status = using(
      (arena) => start(
        port.toString().toNativeUtf8(allocator: arena),
        directory.toNativeUtf8(allocator: arena),
        access.usersJson.toNativeUtf8(allocator: arena),
        access.anonymous && access.anonymousReadOnly ? 1 : 0,
        services.startMask(davAtRoot),
      ),
    );
    if (status != 0) {
      throw switch (status) {
        -1 => StartFailure.folder,
        -2 => StartFailure.port,
        _ => StartFailure.unavailable,
      };
    }
  });

  @override
  Future<void> stop() => Isolate.run(() {
    DynamicLibrary.open(
      _path,
    ).lookupFunction<Void Function(), void Function()>('StopServer')();
  });
}
