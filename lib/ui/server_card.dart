import 'package:flutter/material.dart';

import '../language.dart';
import '../server/controller.dart';
import 'beacon.dart';
import 'theme.dart';

class ServerCard extends StatelessWidget {
  const ServerCard({
    super.key,
    required this.controller,
    required this.onToggle,
    required this.onCopy,
    required this.onOpen,
  });

  final ServerController controller;
  final VoidCallback onToggle;
  final ValueChanged<String> onCopy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = Language.of(context);
    final running = controller.running;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = running ? const Color(0xff8bffca) : const Color(0xffd6c8f4);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30613aae),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: running ? 1.0 : 0.0),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                builder: (_, progress, _) =>
                    CustomPaint(painter: Beacon(progress)),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 17, 148, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          boxShadow: running
                              ? [
                                  BoxShadow(
                                    color: color.withAlpha(90),
                                    blurRadius: 7,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : [],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.status(running),
                        style: titleStyle.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _addressRow(context, t, dav: false),
                  _addressRow(context, t, dav: true),
                  const SizedBox(height: 13),
                  FilledButton.icon(
                    onPressed: controller.busy ? null : onToggle,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: purple,
                      disabledForegroundColor: purple,
                      disabledBackgroundColor: Colors.white,
                      minimumSize: const Size(116, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: titleStyle,
                    ),
                    icon: AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(scale: animation, child: child),
                      ),
                      child: Icon(
                        running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        key: ValueKey(running),
                        size: 18,
                      ),
                    ),
                    label: Text(running ? t.stop : t.start),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addressRow(BuildContext context, Language t, {required bool dav}) {
    final enabled = dav
        ? controller.services.hasDav
        : controller.services.hasWeb;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: enabled ? 1.0 : 0.0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : kThemeChangeDuration,
      builder: (_, progress, _) {
        final color = Color.lerp(Colors.white54, Colors.white, progress)!;
        final iconColor = Color.lerp(Colors.white38, Colors.white, progress)!;
        final address = dav ? controller.davAddress : controller.address;
        final actionStyle = IconButton.styleFrom(
          fixedSize: const Size.square(32),
          minimumSize: const Size.square(32),
          padding: EdgeInsets.zero,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white38,
          hoverColor: Colors.white.withAlpha(32),
        );
        return Row(
          children: [
            Container(
              width: 60,
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha((16 + 20 * progress).round()),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                dav ? 'WebDAV' : t.web,
                textAlign: TextAlign.center,
                style: titleStyle.copyWith(fontSize: 11, color: color),
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Tooltip(
                message: address,
                excludeFromSemantics: true,
                child: Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  semanticsLabel: dav
                      ? 'WebDAV $address'
                      : '${t.address} $address',
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.bold,
                    letterSpacing: .3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: dav ? t.copyDav : t.copyAddress,
              onPressed: enabled ? () => onCopy(address) : null,
              style: actionStyle,
              // Avoid animating each tween frame again via IconButton's theme.
              icon: Icon(Icons.copy_rounded, size: 17, color: iconColor),
            ),
            if (!dav)
              IconButton(
                tooltip: t.openAddress,
                onPressed: enabled && controller.running && !controller.busy
                    ? onOpen
                    : null,
                style: actionStyle,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
              ),
          ],
        );
      },
    );
  }
}
