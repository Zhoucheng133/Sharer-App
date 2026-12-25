import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharer_app/main.dart';
import 'package:sharer_app/server/access.dart';
import 'package:sharer_app/server/controller.dart';
import 'package:sharer_app/server/native_server.dart';

class _Server implements ShareServer {
  Access? active;

  @override
  Future<void> start(String directory, int port, Access access) async {
    active = access;
  }

  @override
  Future<void> stop() async {
    active = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await (FontLoader(
      'PuHui',
    )..addFont(rootBundle.load('fonts/AlibabaPuHuiTi-3-Regular.ttf'))).load();
  });

  test(
    'legacy credentials are migrated without persisting passwords',
    () async {
      SharedPreferences.setMockInitialValues({
        'username': 'alice',
        'password': 'secret',
        'port': '9070',
        'path': '/shared',
      });
      final prefs = await SharedPreferences.getInstance();
      final controller = ServerController(prefs, _Server());
      expect(controller.directory, '/shared');
      expect(controller.port, '9070');
      expect(controller.access.anonymous, isFalse);
      expect(controller.access.users.single.password, 'secret');
      await controller.access.save(prefs);
      expect(prefs.containsKey('password'), isFalse);
      expect(prefs.getString('access'), isNot(contains('secret')));
      final next = Access.load(prefs);
      expect(next.users.single.name, 'alice');
      expect(next.valid, isFalse);
      expect(next.anonymous, isFalse);
    },
  );

  for (final dark in [false, true]) {
    testWidgets('dashboard controls, permissions and locale (dark=$dark)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(620, 550);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      SharedPreferences.setMockInitialValues({
        'langIndex': 1,
        'path': '/Users/Shared',
      });
      final prefs = await SharedPreferences.getInstance();
      final server = _Server();
      final controller = ServerController(prefs, server)
        ..host = '192.168.1.120';
      await tester.pumpWidget(SharerApp(prefs: prefs, controller: controller));
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      expect(find.text('http://192.168.1.120:8080'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '65536');
      await tap(find.text('启动服务'));
      expect(controller.running, isFalse);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '9000');
      await tap(find.text('访问权限'));
      await tap(find.byType(SwitchListTile));
      await tap(find.text('保存'));
      await tap(find.text('启动服务'));
      expect(server.active?.anonymousReadOnly, isTrue);
      expect(controller.editable, isFalse);
      expect(find.byTooltip('在浏览器中打开'), findsOneWidget);
      expect(find.text('http://192.168.1.120:9000'), findsOneWidget);
      await tap(find.text('停止服务'));
      expect(server.active, isNull);
      await tap(find.byTooltip('语言'));
      await tester.tapAt(tester.getCenter(find.text('English')));
      await tester.pumpAndSettle();
      expect(prefs.getInt('langIndex'), 0);
      await tap(find.text('Permissions'));
      await tap(find.text('Sign-in required'));
      await tap(find.text('Add user'));
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      for (var i = 0; i < 4; ++i) {
        await tester.enterText(fields.at(i), i.isEven ? 'user' : 'pw');
      }
      await tap(find.text('Save'));
      expect(find.text('Duplicate name'), findsNWidgets(2));
      await tester.enterText(fields.at(2), 'user2');
      await tap(find.text('Save'));
      expect(controller.access.users.map((u) => u.name), ['user', 'user2']);
      expect(find.text('2 users'), findsOneWidget);
    });
  }
}
