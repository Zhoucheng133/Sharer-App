import 'package:flutter/material.dart';

import '../language.dart';
import 'theme.dart';

class SharerAboutDialog extends StatelessWidget {
  const SharerAboutDialog({
    super.key,
    required this.version,
    required this.onGitHub,
  });

  final String version;
  final VoidCallback onGitHub;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final t = Language.of(context);
    return Dialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 352,
        child: SingleChildScrollView(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
                child: Column(
                  children: [
                    Image.asset('icon/icon.png', width: 84, height: 84),
                    const SizedBox(height: 10),
                    Text(
                      'Sharer',
                      style: titleStyle.copyWith(
                        fontSize: 26,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'v$version',
                      style: titleStyle.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: 24),
                    Material(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ListTileTheme(
                        data: ListTileThemeData(
                          iconColor: colors.primary,
                          titleTextStyle: titleStyle.copyWith(
                            color: colors.onSurface,
                          ),
                          minTileHeight: 50,
                          minLeadingWidth: 20,
                          horizontalTitleGap: 12,
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.code_rounded, size: 20),
                              title: const Text('GitHub'),
                              trailing: const Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                              ),
                              onTap: onGitHub,
                            ),
                            Divider(
                              height: 1,
                              indent: 48,
                              color: colors.outlineVariant,
                            ),
                            ListTile(
                              leading: const Icon(
                                Icons.description_outlined,
                                size: 20,
                              ),
                              title: Text(t.licenses),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                              ),
                              onTap: () => showLicensePage(
                                context: context,
                                applicationName: 'Sharer',
                                applicationVersion: version,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '© ${DateTime.now().year} 周诚  ·  MIT License',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(top: 10, right: 10, child: CloseButton()),
            ],
          ),
        ),
      ),
    );
  }
}
