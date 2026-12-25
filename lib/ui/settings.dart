import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../language.dart';
import '../server/access.dart';
import '../server/controller.dart';
import '../server/native_server.dart';
import 'theme.dart';

class Settings extends StatelessWidget {
  const Settings({
    super.key,
    required this.controller,
    required this.onBrowse,
    required this.onManage,
  });

  final ServerController controller;
  final VoidCallback onBrowse;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final t = Language.of(context);
    final colors = Theme.of(context).colorScheme;
    final browse = controller.editable ? onBrowse : null;
    final path = controller.directory;
    final port = _Panel(
      title: t.port,
      icon: Icons.router_outlined,
      child: TextFormField(
        initialValue: controller.port,
        onChanged: controller.changePort,
        readOnly: !controller.editable,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(5),
        ],
        keyboardType: TextInputType.number,
        style: const TextStyle(
          fontSize: 16,
          height: 1.3,
          fontWeight: FontWeight.w500,
        ),
        decoration: const InputDecoration(
          hintText: '8080',
          contentPadding: EdgeInsets.symmetric(horizontal: 17, vertical: 13),
        ),
      ),
    );
    final permissions = _Panel(
      title: t.access,
      icon: Icons.shield_outlined,
      onTap: controller.editable ? onManage : null,
      child: _AccessSummary(controller.access),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              t.settings,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            const Spacer(),
            SegmentedButton<Services>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: Services.web,
                  label: Text(t.web),
                  icon: const Icon(Icons.language_rounded),
                ),
                const ButtonSegment(
                  value: Services.dav,
                  label: Text('WebDAV'),
                  icon: Icon(Icons.dns_outlined),
                ),
                ButtonSegment(
                  value: Services.both,
                  label: Text(t.both),
                  icon: const Icon(Icons.layers_outlined),
                ),
              ],
              selected: {controller.services},
              onSelectionChanged: controller.editable
                  ? (values) => controller.selectServices(values.single)
                  : null,
              style:
                  SegmentedButton.styleFrom(
                    minimumSize: const Size(90, 36),
                    textStyle: titleStyle,
                    iconSize: 16,
                    side: BorderSide(color: colors.outlineVariant),
                  ).copyWith(
                    backgroundColor: WidgetStateProperty.fromMap({
                      WidgetState.selected: controller.editable
                          ? colors.primary
                          : colors.primaryContainer,
                      WidgetState.any: colors.surface,
                    }),
                    foregroundColor: WidgetStateProperty.fromMap({
                      WidgetState.selected: controller.editable
                          ? colors.onPrimary
                          : colors.onPrimaryContainer,
                      WidgetState.disabled: colors.onSurface.withAlpha(100),
                      WidgetState.any: colors.onSurface,
                    }),
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Panel(
          title: t.directory,
          icon: Icons.folder_outlined,
          child: Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: path.isEmpty ? t.choose : path,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: InkWell(
                      onTap: browse,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            path.isEmpty ? t.choose : path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              letterSpacing: .25,
                              color: path.isEmpty
                                  ? colors.onSurfaceVariant
                                  : colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: browse,
                icon: const Icon(Icons.drive_folder_upload_outlined, size: 17),
                label: Text(t.browse),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(82, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  textStyle: titleStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 490) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [port, const SizedBox(height: 12), permissions],
              );
            }
            return Row(
              children: [
                Expanded(child: port),
                const SizedBox(width: 12),
                Expanded(child: permissions),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.icon,
    required this.child,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(title, style: titleStyle)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(height: 46, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessSummary extends StatelessWidget {
  const _AccessSummary(this.access);

  final Access access;

  @override
  Widget build(BuildContext context) {
    final t = Language.of(context);
    final colors = Theme.of(context).colorScheme;
    final anonymous = access.anonymous;
    final background = anonymous
        ? colors.secondaryContainer
        : colors.primaryContainer;
    final foreground = anonymous
        ? colors.onSecondaryContainer
        : colors.onPrimaryContainer;
    final users = access.users;
    final readers = users.where((user) => user.readOnly).length;
    final name = anonymous
        ? t.anonymous
        : users.length == 1
        ? users.single.name
        : t.userCount(users.length);
    final permission = anonymous
        ? (access.anonymousReadOnly ? t.readOnly : null)
        : users.length == 1
        ? (users.single.readOnly ? t.readOnly : t.fullAccess)
        : null;
    final caption = switch (anonymous) {
      true => access.anonymousReadOnly ? t.publicRead : t.publicWrite,
      false when !access.valid => t.missingPasswords,
      false when users.length == 1 => t.account,
      false => t.permissions(readers, users.length - readers),
    };
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            anonymous ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
            size: 18,
            color: foreground,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                  ),
                  if (permission != null)
                    Text(
                      ' · $permission',
                      style: titleStyle.copyWith(color: colors.primary),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: .1,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
