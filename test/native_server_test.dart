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
      Future<String> request(
        String method,
        String path,
        int status, {
        Account? user,
        String? body,
      }) async {
        final req = await client.openUrl(method, root.resolve(path));
        if (user != null) {
          final pair = utf8.encode('${user.name}:${user.password}');
          req.headers.set(
            HttpHeaders.authorizationHeader,
            'Basic ${base64Encode(pair)}',
          );
        }
        if (method == 'PROPFIND') req.headers.set('Depth', '1');
        if (body != null) req.write(body);
        final response = await req.close();
        final data = await response.transform(utf8.decoder).join();
        expect(response.statusCode, status, reason: '$method $path');
        return data;
      }

      await request('PROPFIND', '/dav', 404);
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

      await server.start(directory.path, port, guest, services: Services.dav);
      await request('GET', '/', 404);
      await request('GET', '/api/auth', 404);
      await request('POST', '/api/list', 404);
      await request('PROPFIND', '/dav', 207);
      await request('PUT', '/dav/no.txt', 403, body: 'no');
      await server.stop();

      await File('${directory.path}/sample.txt').writeAsString('sample');
      await server.start(
        directory.path,
        port,
        guest,
        services: Services.dav,
        davAtRoot: true,
      );
      expect(await request('PROPFIND', '/', 207), contains('>/sample.txt<'));
      expect(await request('GET', '/sample.txt', 200), 'sample');
      await request('PROPFIND', '/dav', 404);
      await request('PUT', '/no.txt', 403, body: 'no');
      await server.stop();

      const access = Access(
        anonymous: false,
        users: [
          Account(name: '访客', password: 'read', readOnly: true),
          Account(name: 'editor', password: 'edit:1'),
        ],
      );
      await server.start(
        directory.path,
        port,
        access,
        services: Services.both,
        davAtRoot: true,
      );
      await request('PROPFIND', '/dav', 401);
      await request(
        'PROPFIND',
        '/dav',
        401,
        user: const Account(name: 'editor', password: 'wrong'),
      );
      for (final account in access.users) {
        final login = await client.postUrl(root.resolve('/api/login'));
        login.headers.contentType = ContentType.json;
        login.write(
          jsonEncode({'name': account.name, 'password': account.password}),
        );
        final response = await login.close();
        expect(response.statusCode, HttpStatus.ok);
        final auth = jsonDecode(await response.transform(utf8.decoder).join());
        expect(auth['username'], account.name);
        expect(auth['readOnly'], account.readOnly);
        await request('PROPFIND', '/dav', 207, user: account);
        await request(
          'PUT',
          '/dav/shared.txt',
          account.readOnly ? 403 : 201,
          user: account,
          body: 'shared',
        );
        final mkdir = await client.postUrl(root.resolve('/api/mkdir'));
        mkdir.cookies.addAll(response.cookies);
        mkdir.headers.contentType = ContentType.json;
        mkdir.write(jsonEncode({'path': '/', 'name': 'web'}));
        final result = await mkdir.close();
        expect(result.statusCode, account.readOnly ? 403 : 200);
        await result.drain<void>();
      }
      final reader = access.users.first;
      expect(
        await request('PROPFIND', '/dav/', 207, user: reader),
        contains('/dav/web/'),
      );
      expect(
        await request('GET', '/dav/shared.txt', 200, user: reader),
        'shared',
      );
      await request('DELETE', '/dav/shared.txt', 403, user: reader);
      await request('GET', '/api/raw?path=shared.txt', 401);
    },
    skip: !Platform.isMacOS && !Platform.isWindows,
  );
}
