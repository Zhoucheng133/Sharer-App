import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharer_app/ui/about_dialog.dart';
import 'package:sharer_app/ui/theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('About dialog in ${brightness.name} mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(620, 610));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: sharerTheme(brightness),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SharerAboutDialog(
                    version: '2.0.0',
                    onGitHub: () => opened = true,
                  ),
                ),
                child: const Text('About'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('v2.0.0'), findsOneWidget);
      expect(find.text('Open source licenses'), findsOneWidget);
      await tester.tap(find.text('GitHub'));
      expect(opened, isTrue);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(SharerAboutDialog), findsNothing);
    });
  }
}
