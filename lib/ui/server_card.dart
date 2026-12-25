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
  final VoidCallback onCopy;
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
              padding: const EdgeInsets.fromLTRB(22, 17, 195, 17),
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
                  _addressRow(t),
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

  Widget _addressRow(Language t) {
    final actionStyle = IconButton.styleFrom(
      fixedSize: const Size.square(32),
      minimumSize: const Size.square(32),
      padding: EdgeInsets.zero,
      foregroundColor: Colors.white,
      hoverColor: Colors.white.withAlpha(32),
    );
    return Row(
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              controller.address,
              semanticsLabel: '${t.address} ${controller.address}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                height: 1.3,
                fontWeight: FontWeight.bold,
                letterSpacing: .3,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: t.copyAddress,
          onPressed: onCopy,
          style: actionStyle,
          icon: const Icon(Icons.copy_rounded, size: 17),
        ),
        // Reserve the open button’s space so the URL does not resize.
        if (controller.running)
          IconButton(
            tooltip: t.openAddress,
            onPressed: controller.busy ? null : onOpen,
            style: actionStyle,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
          )
        else
          const SizedBox(width: 32),
      ],
    );
  }
}
