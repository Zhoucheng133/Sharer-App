import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'language.dart';
import 'server/controller.dart';
import 'server/native_server.dart';
import 'ui/dashboard.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = ServerController(prefs, NativeServer());
  if (prefs.containsKey('username') || prefs.containsKey('password')) {
    await controller.access.save(prefs);
  }
  await controller.refreshAddress();
  final windowSize = Platform.isMacOS
      ? const Size(620, 610)
      : const Size(620, 620);
  await windowManager.waitUntilReadyToShow(
    WindowOptions(
      title: 'Sharer',
      size: windowSize,
      minimumSize: windowSize,
      maximumSize: windowSize,
      center: true,
      titleBarStyle: TitleBarStyle.hidden,
    ),
  );
  await windowManager.setResizable(false);
  await windowManager.setMaximizable(false);
  await windowManager.setPreventClose(true);
  runApp(SharerApp(prefs: prefs, controller: controller));
  await WidgetsBinding.instance.endOfFrame;
  await windowManager.show();
  await windowManager.focus();
}

class SharerApp extends StatefulWidget {
  const SharerApp({super.key, required this.prefs, required this.controller});

  final SharedPreferences prefs;
  final ServerController controller;

  @override
  State<SharerApp> createState() => _SharerAppState();
}

class _SharerAppState extends State<SharerApp> {
  late Language _language = Language.resolve(
    WidgetsBinding.instance.platformDispatcher.locale,
    widget.prefs.getInt('langIndex'),
  );

  late final _themeMode = ValueNotifier(
    ThemeMode.values.firstWhere(
      (mode) => mode.name == widget.prefs.getString('themeMode'),
      orElse: () => ThemeMode.system,
    ),
  )..addListener(_changeTheme);

  void _changeTheme() {
    setState(() {});
    widget.prefs.setString('themeMode', _themeMode.value.name);
  }

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  void _changeLanguage(Language language) {
    setState(() => _language = language);
    widget.prefs.setInt('langIndex', language.index);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sharer',
      debugShowCheckedModeBanner: false,
      theme: sharerTheme(Brightness.light),
      themeMode: _themeMode.value,
      darkTheme: sharerTheme(Brightness.dark),
      locale: _language.locale,
      supportedLocales: Language.values.map((lang) => lang.locale),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Dashboard(
        controller: widget.controller,
        themeMode: _themeMode,
        onLanguageChanged: _changeLanguage,
      ),
    );
  }
}
