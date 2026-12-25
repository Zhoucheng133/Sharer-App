import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharer_app/server/access.dart';
import 'package:sharer_app/server/native_server.dart';

void main() {
  test(
    'the bundled library serves Sharer and enforces guest and user permissions',
    () async {
      final directory = await Directory.systemTemp.createTemp('sharer-test-');
      addTearDown(() => directory.delete(recursive: true));
      final file = Platform.isMacOS
          ? 'macos/libserver.dylib'
          : 'windows/libserver.dll';
      final server = NativeServer(libraryPath: File(file).absolute.path);
      addTearDown(server.stop);
      final socket = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      final port = socket.port;
      const guest = Access(anonymousReadOnly: true);
      try {
        await expectLater(
          server.start(directory.path, port, guest),
          throwsA(StartFailure.port),
        );
      } finally {
        await socket.close();
      }
      await expectLater(
        server.start('${directory.path}/missing', port, guest),
        throwsA(StartFailure.folder),
      );
      await server.start(directory.path, port, guest);
      final client = HttpClient()..findProxy = (_) => 'DIRECT';
      addTearDown(() => client.close(force: true));

      final root = Uri.parse('http://127.0.0.1:$port/');
      final page = await (await client.getUrl(root)).close();
      expect(
        await page.transform(utf8.decoder).join(),
        contains('<title>Sharer</title>'),
      );
      final denied = await (await client.postUrl(
        root.resolve('/api/mkdir'),
      )).close();
      expect(denied.statusCode, HttpStatus.forbidden);
      await denied.drain<void>();
      await server.stop();

      const access = Access(
        anonymous: false,
        users: [
          Account(name: '访客', password: 'read', readOnly: true),
          Account(name: 'editor', password: 'edit:1'),
        ],
      );
      await server.start(directory.path, port, access);
      for (final account in access.users) {
        final request = await client.postUrl(root.resolve('/api/login'));
        request.headers.contentType = ContentType.json;
        request.write(
          jsonEncode({'name': account.name, 'password': account.password}),
        );
        final response = await request.close();
        expect(response.statusCode, HttpStatus.ok);
        final auth = jsonDecode(await response.transform(utf8.decoder).join());
        expect(auth['username'], account.name);
        expect(auth['readOnly'], account.readOnly);
      }
    },
    skip: !Platform.isMacOS && !Platform.isWindows,
  );
}
