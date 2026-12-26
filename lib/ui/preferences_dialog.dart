import 'package:flutter/material.dart';

import '../language.dart';
import '../server/controller.dart';
import 'theme.dart';

class PreferencesDialog extends StatelessWidget {
  const PreferencesDialog({
    super.key,
    required this.controller,
    required this.onLanguageChanged,
    required this.themeMode,
  });

  final ServerController controller;
  final ValueChanged<Language> onLanguageChanged;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  Widget build(BuildContext context) {
    final t = Language.of(context);
    final colors = Theme.of(context).colorScheme;
    final segmentStyle = SegmentedButton.styleFrom(
      textStyle: titleStyle,
      selectedBackgroundColor: colors.primary,
      selectedForegroundColor: colors.onPrimary,
      side: BorderSide(color: colors.outlineVariant),
    );
    return AlertDialog(
      scrollable: true,
      title: Row(
        children: [
          Expanded(
            child: Text(
              t.preferences,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
            ),
          ),
          const CloseButton(),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.language, style: titleStyle),
            const SizedBox(height: 10),
            SegmentedButton<Language>(
              showSelectedIcon: false,
              segments: [
                for (final language in Language.values)
                  ButtonSegment(value: language, label: Text(language.label)),
              ],
              selected: {t},
              onSelectionChanged: (values) => onLanguageChanged(values.single),
              style: segmentStyle,
            ),
            const SizedBox(height: 20),
            Text(t.darkMode, style: titleStyle),
            const SizedBox(height: 10),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: themeMode,
              builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(t.automatic),
                  ),
                  ButtonSegment(value: ThemeMode.light, label: Text(t.light)),
                  ButtonSegment(value: ThemeMode.dark, label: Text(t.dark)),
                ],
                selected: {mode},
                onSelectionChanged: (values) => themeMode.value = values.single,
                style: segmentStyle,
              ),
            ),
            const SizedBox(height: 20),
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => SwitchListTile(
                splashRadius: 0,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: colors.surfaceContainerHighest,
                title: Text(t.davAtRoot, style: titleStyle),
                subtitle: Text(
                  controller.editable ? t.davAtRootHint : t.stopToChange,
                  style: const TextStyle(fontSize: 12),
                ),
                value: controller.davAtRoot,
                onChanged: controller.editable ? controller.setDavAtRoot : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
