import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'style.dart';
import '../features/pain_map/pain_map.dart';

class Orb extends StatefulWidget {
  final double level;
  final bool active;
  const Orb({super.key, this.level = 0, this.active = false});
  @override
  State<Orb> createState() => _OrbState();
}

class _OrbState extends State<Orb> with SingleTickerProviderStateMixin {
  late final a =
      AnimationController(vsync: this, duration: const Duration(seconds: 8));
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (studio.animate(context)) {
      final d = Duration(
          milliseconds:
              ((widget.active ? 2800 : 9000) / studio.n('Speed')).round());
      if (!a.isAnimating || a.duration != d) {
        a.duration = d;
        a.repeat();
      }
    } else {
      a.stop();
    }
    return RepaintBoundary(
        child: AnimatedBuilder(
            animation: a,
            builder: (context, _) => CustomPaint(
                painter: _Ribbon(a.value * 2 * math.pi,
                    studio.animate(context) ? widget.level : 0),
                size: const Size.square(132))));
  }
}

class _Ribbon extends CustomPainter {
  final double t, level;
  _Ribbon(this.t, this.level);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide * .35;
    final colors = [studio.safe('Orb'), studio.secondary, studio.safe('Orb')];
    canvas.drawCircle(
        c,
        r * 1.39,
        Paint()
          ..shader = RadialGradient(colors: [
            colors[0].withValues(alpha: .36),
            Colors.transparent
          ]).createShader(Rect.fromCircle(center: c, radius: r * 1.39)));
    for (int j = 0; j < 15; j++) {
      final path = Path();
      for (int i = 0; i <= 120; i++) {
        final a = i * math.pi / 60;
        final point = c +
            Offset.fromDirection(
                a,
                r *
                    (.82 +
                        .12 * math.cos(3 * a + t + j * .23) +
                        (.11 + level * .12) * math.sin(4 * a - t + j * .28)));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width / 102
            ..shader = SweepGradient(
                    colors: colors
                        .map((e) => e.withValues(alpha: .3 + j * .04))
                        .toList(),
                    transform: GradientRotation(t))
                .createShader(Offset.zero & size));
    }
  }

  @override
  bool shouldRepaint(_Ribbon old) => true;
}

class PainDial extends StatelessWidget {
  final double value;
  final ValueChanged<double>? onChanged;
  const PainDial(this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = painColor(context, value.round());
    return Center(
        child: GestureDetector(
            onPanUpdate: (d) {
              final a = (d.localPosition - const Offset(76, 76)).direction;
              final n = ((a - math.pi * .75) % (math.pi * 2)) / (math.pi * 1.5);
              if (n <= 1.05 && onChanged != null) {
                final v = (1 + n * 9).roundToDouble().clamp(1.0, 10.0);
                if (v != value) {
                  HapticFeedback.selectionClick();
                  onChanged!(v);
                }
              }
            },
            child: SizedBox.square(
                dimension: 152,
                child: CustomPaint(
                    painter: _Arc(value, c),
                    child: Center(
                        child: Padding(
                            padding: const EdgeInsets.all(26),
                            child: FittedBox(
                                child: Text('${value.round()} / 10',
                                    style: TextStyle(
                                        color: c,
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold)))))))));
  }
}

class _Arc extends CustomPainter {
  final double n;
  final Color c;
  _Arc(this.n, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..color = c.withValues(alpha: .19);
    final box = (Offset.zero & s).deflate(12);
    canvas.drawArc(box, math.pi * .75, math.pi * 1.5, false, p);
    canvas.drawArc(box, math.pi * .75, math.pi * 1.5 * (n - 1) / 9 + .001,
        false, p..color = c);
  }

  @override
  bool shouldRepaint(_Arc o) => true;
}
