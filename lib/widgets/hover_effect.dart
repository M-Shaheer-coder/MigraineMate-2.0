import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class HoverEffect extends StatefulWidget {
  final Widget child;
  final Color? glowColor;
  final double scale;
  final double radius;
  final Duration duration;

  const HoverEffect({
    super.key,
    required this.child,
    this.glowColor,
    this.scale = 1.025,
    this.radius = 22,
    this.duration = const Duration(milliseconds: 180),
  });

  @override
  State<HoverEffect> createState() => _HoverEffectState();
}

class _HoverEffectState extends State<HoverEffect> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.comfortMode,
      builder: (context, isComfort, child) {
        final themeGlow = widget.glowColor ??
            (isComfort ? ComfortColors.primary : AppColors.modernLavender);

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: AnimatedScale(
            scale: hovered ? widget.scale : 1,
            duration: widget.duration,
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: widget.duration,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                boxShadow: hovered
                    ? [
                        BoxShadow(
                          color: themeGlow.withValues(alpha: 0.30),
                          blurRadius: widget.radius,
                          spreadRadius: 1,
                        ),
                      ]
                    : [],
              ),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
