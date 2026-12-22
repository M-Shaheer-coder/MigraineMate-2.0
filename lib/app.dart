import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_gate.dart';
import 'studio/style.dart';

class MigraineMateApp extends StatelessWidget {
  const MigraineMateApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([studio, ThemeController.comfortMode]),
      builder: (context, _) {
        final comfort = ThemeController.comfortMode.value;
        final active = !comfort && studio.motion && studio.i('Transition') != 4;
        final base = comfort ? AppTheme.comfort : AppTheme.dark;
        final font = [null, 'serif', 'monospace'][studio.i('Font')];
        return MaterialApp(
            title: 'Migraine Mate',
            debugShowCheckedModeBanner: false,
            theme: base.copyWith(
                textTheme: base.textTheme.apply(
                    fontFamily: font, fontSizeFactor: studio.n('Type size'))),
            themeAnimationDuration: active
                ? Duration(milliseconds: (280 / studio.n('Speed')).round())
                : Duration.zero,
            builder: (context, child) => Stack(fit: StackFit.expand, children: [
                  child!,
                  if (active &&
                      !MediaQuery.disableAnimationsOf(context) &&
                      studio.name != 'Custom' &&
                      studio.i('Transition') > 0)
                    IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                            key: ValueKey(studio.name),
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(
                                milliseconds:
                                    (590 / studio.n('Speed')).round()),
                            builder: (context, t, _) =>
                                CustomPaint(painter: _Wave(t))))
                ]),
            home: const _Launch());
      });
}

class _Wave extends CustomPainter {
  final double t;
  _Wave(this.t);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = studio.accent.withValues(alpha: .24 * math.sin(math.pi * t))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 48;
    final m = studio.i('Transition');
    if (m == 5 || m == 7) {
      final origin = s.center(Offset.zero);
      for (int j = 0; j < 96; j++) {
        final theta = j * 2.39996 + t * .72;
        final d = Offset.fromDirection(
            theta,
            s.longestSide *
                (.15 + .6 * (j % 17) / 16) *
                Curves.easeOut.transform(t));
        final tint = j.isEven ? studio.accent : studio.secondary;
        p.color = tint.withValues(alpha: .56 * math.sin(math.pi * t));
        if (m == 5) {
          c.drawCircle(origin + d, 1.0 + j % 4, p..style = PaintingStyle.fill);
        } else {
          c.drawLine(origin + d * .7, origin + d, p..strokeWidth = 2);
        }
      }
    } else if (m == 6) {
      for (int n = 0; n < 4; n++) {
        final path = Path();
        for (int i = 0; i <= 48; i++) {
          final x = i * s.width / 48;
          final y = (1.25 - 1.5 * t) * s.height +
              28 * math.sin(i * .15 + 6 * t + n * .8) +
              22 * n;
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        c.drawPath(
            path,
            p
              ..color = Color.lerp(studio.accent, studio.secondary, n / 3)!
                  .withValues(alpha: .16 * math.sin(math.pi * t))
              ..strokeWidth = 26);
      }
    } else if (m == 2) {
      c.drawLine(Offset(s.width * t, 0), Offset(s.width * t - 70, s.height), p);
    } else {
      c.drawCircle(
          s.center(Offset.zero), s.longestSide * (m == 3 ? 1 - t : t), p);
    }
  }

  @override
  bool shouldRepaint(_Wave old) => true;
}

class _Launch extends StatefulWidget {
  const _Launch();
  @override
  State<_Launch> createState() => _LaunchState();
}

class _LaunchState extends State<_Launch> {
  bool done = false;
  void skip() {
    if (mounted) setState(() => done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (done || !studio.animate(context)) {
      done = true;
      return const AuthGate();
    }
    return Scaffold(
        body: SafeArea(
            child: Stack(children: [
      Center(
          child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1450),
              tween: Tween(begin: 0, end: 1),
              onEnd: skip,
              builder: (context, t, _) => CustomPaint(
                  painter: _Swarm(t),
                  child: Transform.scale(
                      scale: .6 + .4 * Curves.easeOutBack.transform(t),
                      child: Opacity(
                          opacity: t,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(42),
                              child: Image.asset('assets/mark.png',
                                  width: 160))))))),
      Align(
          alignment: Alignment.bottomRight,
          child: TextButton(onPressed: skip, child: const Text('Skip')))
    ])));
  }
}

class _Swarm extends CustomPainter {
  final double t;
  _Swarm(this.t);
  @override
  void paint(Canvas c, Size s) {
    for (int i = 0; i < 120; i++) {
      c.drawCircle(
          s.center(Offset.zero) +
              Offset.fromDirection(
                  i * 2.4 + t * 2, (1 - t) * (120 + i * 2) + 48),
          1 + i % 3.0,
          Paint()
            ..color = (i.isEven ? studio.accent : studio.secondary)
                .withValues(alpha: 1 - t));
    }
  }

  @override
  bool shouldRepaint(_Swarm old) => true;
}
