import 'package:flutter/material.dart';

import '../language.dart';
import '../server/controller.dart';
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
    final actionStyle = IconButton.styleFrom(
      fixedSize: const Size.square(32),
      minimumSize: const Size.square(32),
      padding: EdgeInsets.zero,
      foregroundColor: Colors.white,
      hoverColor: Colors.white.withAlpha(32),
    );
    final color = running ? const Color(0xff8bffca) : const Color(0xffd6c8f4);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff6137ac), Color(0xff8053cf)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30613aae),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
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
                  const Spacer(),
                  Icon(
                    Icons.podcasts_rounded,
                    color: running ? color : Colors.white.withAlpha(200),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xffe8dbff),
                            height: 1.4,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        SizedBox(
                          height: 32,
                          child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(
                              controller.address,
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
                      ],
                    ),
                  ),
                  if (running)
                    IconButton(
                      tooltip: t.openAddress,
                      onPressed: controller.busy ? null : onOpen,
                      style: actionStyle,
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    ),
                  IconButton(
                    tooltip: t.copyAddress,
                    onPressed: onCopy,
                    style: actionStyle,
                    icon: const Icon(Icons.copy_rounded, size: 17),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: controller.busy ? null : onToggle,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: purple,
                      disabledForegroundColor: purple,
                      disabledBackgroundColor: Colors.white,
                      minimumSize: const Size(116, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: titleStyle,
                    ),
                    icon: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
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
            ],
          ),
        ),
      ),
    );
  }
}
