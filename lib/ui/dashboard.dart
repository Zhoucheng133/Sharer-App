import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';

import '../language.dart';
import '../server/access.dart';
import '../server/controller.dart';
import '../server/native_server.dart';
import 'about_dialog.dart';
import 'access_dialog.dart';
import 'preferences_dialog.dart';
import 'server_card.dart';
import 'settings.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.controller,
    required this.onLanguageChanged,
    required this.themeMode,
  });

  final ServerController controller;
  final ValueChanged<Language> onLanguageChanged;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WindowListener {
  ServerController get server => widget.controller;
  Language get t => Language.of(context);
  bool _closing = false;
  bool _aboutOpen = false;
  static const _menu = MethodChannel('sharer/menu');

  Future<void> _showAbout() async {
    if (_aboutOpen) return;
    _aboutOpen = true;
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => SharerAboutDialog(
          version: info.version,
          onGitHub: () => _open('https://github.com/Zhoucheng133/Sharer-App'),
        ),
      );
    } finally {
      _aboutOpen = false;
    }
  }

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    if (Platform.isMacOS) {
      _menu.setMethodCallHandler((call) async {
        if (call.method != 'showAbout') throw MissingPluginException();
        await _showAbout();
      });
    }
  }

  @override
  void dispose() {
    if (Platform.isMacOS) _menu.setMethodCallHandler(null);
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowFocus() => server.refreshAddress();

  @override
  Future<void> onWindowClose() async {
    if (_closing || server.busy) return;
    _closing = true;
    try {
      if (server.running) {
        final quit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(t.status(server.running)),
            content: Text(t.quitHint),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(t.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(t.quit),
              ),
            ],
          ),
        );
        if (quit != true) return;
        await server.stop();
      }
      await windowManager.setPreventClose(false);
      await windowManager.close();
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      _closing = false;
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  void _showError(Object error) {
    final detail = switch (error) {
      StartFailure.port => t.portInUse,
      StartFailure.folder => t.folderError,
      StartFailure.unavailable => t.startError,
      _ => error.toString().replaceFirst('Exception: ', ''),
    };
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.error),
        content: SelectableText(detail),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.ok),
          ),
        ],
      ),
    );
  }

  Future<void> _browse() async {
    try {
      final path = await FilePicker.platform.getDirectoryPath(
        dialogTitle: t.choose,
      );
      if (mounted && path != null) server.selectDirectory(path);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showPreferences() {
    showDialog<void>(
      context: context,
      builder: (_) => PreferencesDialog(
        controller: server,
        onLanguageChanged: widget.onLanguageChanged,
        themeMode: widget.themeMode,
      ),
    );
  }

  Future<void> _manage() async {
    final result = await showDialog<Access>(
      context: context,
      builder: (_) =>
          AccessDialog(access: server.access, dav: server.services.hasDav),
    );
    if (mounted && result != null) await server.changeAccess(result);
  }

  Future<void> _copy(String address) async {
    if (!server.validPort) return _message(t.badPort);
    await Clipboard.setData(ClipboardData(text: address));
    if (mounted) _message(t.copied);
  }

  Future<void> _open(String address) async {
    try {
      final opened = await launchUrl(
        Uri.parse(address),
        mode: LaunchMode.externalApplication,
      );
      if (mounted && !opened) _message(t.browserError);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _toggle() async {
    FocusScope.of(context).unfocus();
    try {
      if (server.running) return await server.stop();
      if (server.directory.isEmpty) return _message(t.choose);
      if (!server.validPort) return _message(t.badPort);
      if (!server.validAccess) {
        await _manage();
        if (!mounted || !server.validAccess) return;
      }
      await server.start();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: server,
        builder: (context, _) => Column(
          children: [
            const _WindowBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(30, 18, 30, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ServerCard(
                      controller: server,
                      onToggle: _toggle,
                      onCopy: _copy,
                      onOpen: () => _open(server.address),
                    ),
                    const SizedBox(height: 18),
                    Settings(
                      controller: server,
                      onBrowse: _browse,
                      onManage: _manage,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 0, 30, 18),
              child: _Footer(
                message: server.host == '127.0.0.1'
                    ? t.localOnly
                    : t.footer(server.services),
                onSettings: _showPreferences,
                onAbout: _showAbout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowBar extends StatelessWidget {
  const _WindowBar();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => windowManager.startDragging(),
              child: const SizedBox.expand(),
            ),
          ),
          if (!Platform.isMacOS) ...[
            WindowCaptionButton.minimize(
              brightness: colors.brightness,
              onPressed: windowManager.minimize,
            ),
            WindowCaptionButton.close(
              brightness: colors.brightness,
              onPressed: windowManager.close,
            ),
          ],
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.message,
    required this.onSettings,
    required this.onAbout,
  });

  final String message;
  final VoidCallback onSettings;
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context) {
    final t = Language.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(Icons.devices_rounded, size: 17, color: color),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              height: 1.4,
              letterSpacing: .15,
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: t.about,
          icon: Icon(Icons.info_outline_rounded, size: 20, color: color),
          onPressed: onAbout,
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: t.preferences,
          icon: Icon(Icons.settings_outlined, size: 20, color: color),
          onPressed: onSettings,
        ),
      ],
    );
  }
}
