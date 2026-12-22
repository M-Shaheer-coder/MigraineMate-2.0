import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

import '../studio/style.dart';

class AuroraBackground extends StatefulWidget {
  final Widget child;
  final bool reducedMotion;

  const AuroraBackground({
    super.key,
    required this.child,
    this.reducedMotion = false,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  late final List<_StarParticle> particles;

  @override
  void initState() {
    super.initState();

    final random = math.Random(42);

    particles = List.generate(
      80,
      (_) => _StarParticle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 0.7 + random.nextDouble() * 1.8,
        speed: 0.025 + random.nextDouble() * 0.09,
        phase: random.nextDouble() * math.pi * 2,
        twinkleSpeed: 1.0 + random.nextDouble() * 2.5,
      ),
    );

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );

    if (!widget.reducedMotion) {
      controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.reducedMotion != widget.reducedMotion) {
      if (widget.reducedMotion) {
        controller.stop();
      } else {
        controller.repeat();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final moving = studio.animate(context) && !widget.reducedMotion;
    final period = Duration(milliseconds: (24000 / studio.n('Speed')).round());
    if (!moving) {
      controller.stop();
    } else if (!controller.isAnimating || controller.duration != period) {
      controller.duration = period;
      controller.repeat();
    }
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.comfortMode,
      builder: (context, _, child) {
        final isComfort = Theme.of(context).brightness == Brightness.light;
        final background =
            isComfort ? ComfortColors.background : studio.background;

        final secondary =
            isComfort ? ComfortColors.elevatedSurface : studio.surface;

        final glowOne = isComfort ? ComfortColors.champagne : studio.accent;

        final glowTwo = isComfort ? ComfortColors.secondary : studio.secondary;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final t = !moving ? 0.15 : controller.value;
            final movement = t * math.pi * 2;

            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    background,
                    secondary,
                    background,
                  ],
                  transform:
                      GradientRotation(studio.n('Angle') * math.pi / 180),
                  begin: Alignment(
                    -1 + 0.15 * math.sin(movement),
                    -1,
                  ),
                  end: Alignment(
                    1,
                    1 + 0.15 * math.cos(movement),
                  ),
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (!isComfort && studio.wallpaper != null)
                    Positioned.fill(
                        child: Opacity(
                            opacity: .14,
                            child: Image.memory(studio.wallpaper!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, e, st) => const SizedBox()))),
                  // Main upper aurora glow.
                  Positioned(
                    left: -120 + 65 * math.sin(movement),
                    top: 40 + 35 * math.cos(movement),
                    child: GlowBlob(
                      color: glowOne.withValues(
                        alpha: isComfort ? 0.10 : 0.13,
                      ),
                      size: 310,
                    ),
                  ),

                  // Lower moving glow.
                  Positioned(
                    right: -130 + 55 * math.cos(movement),
                    bottom: -100 + 35 * math.sin(movement),
                    child: GlowBlob(
                      color: glowTwo.withValues(
                        alpha: isComfort ? 0.12 : 0.12,
                      ),
                      size: 330,
                    ),
                  ),

                  // Small ambient light.
                  Positioned(
                    right: 30,
                    top: 180 + 25 * math.sin(movement),
                    child: GlowBlob(
                      color: glowOne.withValues(
                        alpha: isComfort ? 0.07 : 0.08,
                      ),
                      size: 180,
                    ),
                  ),

                  Positioned(
                    left: 80,
                    bottom: 100,
                    child: GlowBlob(
                      color: glowTwo.withValues(
                        alpha: isComfort ? 0.08 : 0.07,
                      ),
                      size: 190,
                    ),
                  ),

                  // Floating particles and twinkling stars.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _AuroraParticlePainter(
                          progress: t,
                          particles:
                              particles.take(studio.i('Particles')).toList(),
                          sparkleColor: glowOne,
                          secondaryColor: glowTwo,
                        ),
                      ),
                    ),
                  ),

                  // Existing screen content.
                  Material(
                      type: MaterialType.transparency, child: widget.child),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class _StarParticle {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;
  final double twinkleSpeed;

  const _StarParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
    required this.twinkleSpeed,
  });
}

class _AuroraParticlePainter extends CustomPainter {
  final double progress;
  final List<_StarParticle> particles;
  final Color sparkleColor;
  final Color secondaryColor;

  _AuroraParticlePainter({
    required this.progress,
    required this.particles,
    required this.sparkleColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scene = studio.i('Scene');
    if (scene == 4) {
      for (int j = 0; j < 8; j++) {
        final path = Path();
        for (int k = 0; k <= 48; k++) {
          final x = k / 48,
              y = size.height *
                  (.28 +
                      .025 * j +
                      .12 * math.sin(5 * x + progress * math.pi * 2 + j * .15));
          if (k == 0) {
            path.moveTo(0, y);
          } else {
            path.lineTo(x * size.width, y);
          }
        }
        canvas.drawPath(
            path,
            Paint()
              ..color = Color.lerp(sparkleColor, secondaryColor, j / 8)!
                  .withValues(alpha: .16)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);
      }
    }
    for (final particle in particles) {
      final travel = (particle.y +
              progress *
                  (switch (scene) { 1 => -1, 2 => 3, 3 || 5 => 1, _ => 0 }) +
              particle.speed * math.sin(progress * math.pi * 2)) %
          1.0;

      final horizontalDrift = math.sin(
        progress * math.pi * 2 + particle.phase,
      );

      final dx = (particle.x * size.width) + horizontalDrift * 13;

      final dy = travel * size.height;

      final twinkle = (0.35 +
              0.65 *
                  (0.5 +
                      0.5 *
                          math.sin(
                            progress * math.pi * 2 * particle.twinkleSpeed +
                                particle.phase,
                          )))
          .clamp(0.0, 1.0);

      final color = particle.radius > 1.8 ? sparkleColor : secondaryColor;

      final paint = Paint()
        ..color = color.withValues(alpha: 0.48 * twinkle)
        ..style = PaintingStyle.fill;

      if (scene == 1) {
        canvas.drawCircle(
            Offset(dx, dy),
            particle.radius * 4,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1);
        continue;
      }
      if (scene == 2) {
        canvas.drawLine(Offset(dx, dy), Offset(dx, dy + particle.radius * 11),
            paint..strokeWidth = 1.4);
        continue;
      }
      if (scene == 3) {
        canvas.save();
        canvas.translate(dx, dy);
        canvas.rotate(particle.phase + progress * math.pi * 2);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset.zero,
                width: particle.radius * 2.4,
                height: particle.radius * 5),
            paint);
        canvas.restore();
        continue;
      }
      canvas.drawCircle(
        Offset(dx, dy),
        particle.radius,
        paint,
      );

      // Occasional four-point sparkle.
      if (particle.radius > 1.9) {
        final sparklePaint = Paint()
          ..color = sparkleColor.withValues(
            alpha: 0.40 * twinkle,
          )
          ..strokeWidth = 0.8
          ..strokeCap = StrokeCap.round;

        final sparkleSize = particle.radius * 2.4;

        canvas.drawLine(
          Offset(dx - sparkleSize, dy),
          Offset(dx + sparkleSize, dy),
          sparklePaint,
        );

        canvas.drawLine(
          Offset(dx, dy - sparkleSize),
          Offset(dx, dy + sparkleSize),
          sparklePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraParticlePainter oldDelegate) {
    return oldDelegate.particles.length != particles.length ||
        oldDelegate.progress != progress ||
        oldDelegate.sparkleColor != sparkleColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

class GlowBlob extends StatelessWidget {
  final Color color;
  final double size;

  const GlowBlob({
    super.key,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 100,
              spreadRadius: 40,
            ),
          ],
        ),
      ),
    );
  }
}
