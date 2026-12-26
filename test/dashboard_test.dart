import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharer_app/main.dart';
import 'package:sharer_app/server/access.dart';
import 'package:sharer_app/server/controller.dart';
import 'package:sharer_app/server/native_server.dart';
import 'package:sharer_app/ui/beacon.dart';

class _Server implements ShareServer {
  Access? active;
  Services? mode;
  bool? rootRequested;

  @override
  Future<void> start(
    String directory,
    int port,
    Access access, {
    Services services = Services.web,
    bool davAtRoot = false,
  }) async {
    mode = services;
    rootRequested = davAtRoot;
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

  test(
    'Web-only usernames remain usable when switching back from DAV',
    () async {
      SharedPreferences.setMockInitialValues({
        'path': '/shared',
        'services': 'invalid',
      });
      final prefs = await SharedPreferences.getInstance();
      final server = _Server();
      final controller = ServerController(prefs, server);
      expect(controller.services, Services.web);
      await controller.changeAccess(
        const Access(
          anonymous: false,
          users: [Account(name: 'a:b', password: 'secret')],
        ),
      );
      controller.selectServices(Services.both);
      expect(controller.validAccess, isFalse);
      await controller.start();
      expect(server.active, isNull);
      controller.selectServices(Services.web);
      await controller.start();
      expect(server.active?.users.single.name, 'a:b');
      await controller.stop();
    },
  );

  testWidgets('beacon follows start and stop and respects reduced motion', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'path': '/Users/Shared'});
    final prefs = await SharedPreferences.getInstance();
    final controller = ServerController(prefs, _Server());
    await tester.pumpWidget(SharerApp(prefs: prefs, controller: controller));
    await tester.pumpAndSettle();

    double progress() {
      final paint = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter is Beacon,
        ),
      );
      return (paint.painter! as Beacon).progress;
    }

    expect(progress(), 0);
    await controller.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(progress(), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(progress(), 1);

    await controller.stop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(progress(), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(progress(), 0);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await controller.start();
    await tester.pump();
    expect(progress(), 1);
    await controller.stop();
    await tester.pump();
    expect(progress(), 0);
  });

  testWidgets('long Web and WebDAV URLs fit without shrinking', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(620, 610);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'port': '65535',
      'services': 'both',
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = ServerController(prefs, _Server())
      ..host = '192.168.188.188';
    await tester.pumpWidget(SharerApp(prefs: prefs, controller: controller));
    await tester.pumpAndSettle();

    for (final url in [controller.address, controller.davAddress]) {
      final text = find.text(url);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      expect(tester.widget<Text>(text).style!.fontSize, 16);
      expect(paragraph.getTransformTo(null).entry(0, 0), 1);
      expect(paragraph.didExceedMaxLines, isFalse);
    }
  });

  testWidgets('service selection controls both URLs and survives a restart', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(620, 610);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'langIndex': 1, 'path': '/shared'});
    final prefs = await SharedPreferences.getInstance();
    final server = _Server();
    final controller = ServerController(prefs, server)..host = '192.168.1.120';
    await tester.pumpWidget(SharerApp(prefs: prefs, controller: controller));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    bool enabled(String tooltip) =>
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == tooltip,
              ),
            )
            .onPressed !=
        null;

    const url = 'http://192.168.1.120:8080';
    expect(controller.services, Services.web);
    expect(find.text(url), findsOneWidget);
    expect(find.text('$url/dav'), findsOneWidget);
    expect(enabled('复制地址'), isTrue);
    expect(enabled('复制 WebDAV 地址'), isFalse);
    expect(enabled('在浏览器中打开'), isFalse);
    double alpha(String address) =>
        tester.widget<Text>(find.text(address)).style!.color!.a;
    await tester.tap(find.text('WebDAV').last);
    await tester.pump();
    expect(enabled('复制地址'), isFalse);
    expect(enabled('复制 WebDAV 地址'), isTrue);
    final copies = find.byIcon(Icons.copy_rounded);
    double iconAlpha(int index) =>
        tester.widget<Icon>(copies.at(index)).color!.a;
    await tester.pump(kThemeChangeDuration ~/ 2);
    for (final address in [url, '$url/dav']) {
      expect(alpha(address), closeTo((Colors.white54.a + 1) / 2, .001));
    }
    for (final index in [0, 1]) {
      expect(iconAlpha(index), closeTo((Colors.white38.a + 1) / 2, .001));
    }
    await tester.pump(kThemeChangeDuration ~/ 2);
    expect(iconAlpha(0), Colors.white38.a);
    expect(iconAlpha(1), 1);
    expect(alpha(url), Colors.white54.a);
    expect(alpha('$url/dav'), 1);
    expect(find.text(url), findsOneWidget);
    expect(find.text('$url/dav'), findsOneWidget);
    await tap('启动服务');
    expect(server.mode, Services.dav);
    expect(enabled('复制地址'), isFalse);
    expect(enabled('复制 WebDAV 地址'), isTrue);
    expect(enabled('在浏览器中打开'), isFalse);
    await tap('网页');
    expect(controller.services, Services.dav);
    await tap('停止服务');
    await tap('同时开启');
    await tap('启动服务');
    expect(server.mode, Services.both);
    expect(enabled('在浏览器中打开'), isTrue);
    expect(find.text(url), findsOneWidget);
    expect(find.text('$url/dav'), findsOneWidget);
    expect(find.byTooltip('在浏览器中打开'), findsOneWidget);
    expect(find.byTooltip('复制 WebDAV 地址'), findsOneWidget);
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byTooltip('复制 WebDAV 地址'));
    await tester.pumpAndSettle();
    expect(copied, '$url/dav');
    await tester.tap(find.byTooltip('复制地址'));
    await tester.pumpAndSettle();
    expect(copied, url);
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .maxScrollExtent,
      0,
    );
    expect(ServerController(prefs, _Server()).services, Services.both);
  });

  testWidgets('WebDAV root is opt-in, persistent and limited to DAV alone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(620, 610);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'langIndex': 1,
      'path': '/shared',
      'services': 'dav',
    });
    final prefs = await SharedPreferences.getInstance();
    final server = _Server();
    final controller = ServerController(prefs, server)..host = '192.168.1.123';
    await tester.pumpWidget(SharerApp(prefs: prefs, controller: controller));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    const url = 'http://192.168.1.123:8080';
    final settings = find.byTooltip('设置');
    final toggle = find.byType(SwitchListTile);
    final close = find.byType(CloseButton);
    expect(controller.davAddress, '$url/dav');
    await tap(settings);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tap(toggle);
    await tap(close);
    expect(find.text('$url/dav'), findsNothing);
    expect(find.text(url), findsNWidgets(2));
    expect(ServerController(prefs, _Server()).davAtRoot, isTrue);

    await tap(find.text('启动服务'));
    expect(server.rootRequested, isTrue);
    await tap(settings);
    expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);
    await tap(find.text('繁體中文'));
    expect(find.text('設定'), findsOneWidget);
    await tap(find.text('简体中文'));
    await tap(close);
    await tap(find.text('停止服务'));
    await tap(find.text('同时开启'));
    expect(controller.davAddress, '$url/dav');
    await tap(find.text('启动服务'));
    expect(server.rootRequested, isFalse);
    await tap(find.text('停止服务'));
    await tap(find.text('WebDAV').last);
    expect(controller.davAddress, url);
    await tap(settings);
    await tap(toggle);
    await tap(close);
    expect(controller.davAddress, '$url/dav');
    expect(ServerController(prefs, _Server()).davAtRoot, isFalse);
  });

  for (final dark in [false, true]) {
    testWidgets('dashboard controls, permissions and locale (dark=$dark)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(620, 610);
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
      await tap(find.byTooltip('设置'));
      expect(find.text('语言'), findsOneWidget);
      Brightness brightness() =>
          Theme.of(tester.element(find.byType(AlertDialog))).brightness;
      await tap(find.text('深色'));
      expect(brightness(), Brightness.dark);
      expect(prefs.getString('themeMode'), 'dark');
      await tap(find.text('浅色'));
      expect(brightness(), Brightness.light);
      await tap(find.text('自动'));
      expect(brightness(), dark ? Brightness.dark : Brightness.light);
      expect(prefs.getString('themeMode'), 'system');
      await tap(find.text('English'));
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      await tap(find.byType(CloseButton));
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
