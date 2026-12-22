import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pain_location.dart';

// Mesh layout (little endian): vertex count, triangle count, then
// seven floats per vertex (XYZ, normal XYZ, ambient light) and 16-bit indices.
// Both models stay on the device. We read them once, not once per frame.
class PainMesh {
  PainMesh._(this.points, this.faces);
  final Float32List points;
  final Uint16List faces;

  static List<PainMesh>? _cached;
  static List<PainMesh>? get cached => _cached;
  static final Future<List<PainMesh>> models =
      Future.wait([_load('head'), _load('brain')])
          .then((value) => _cached = value);

  static Future<PainMesh> _load(String name) async {
    final data = await rootBundle.load('assets/pain_map/$name.mesh');
    final count = data.getUint32(0, Endian.little);
    final triangles = data.getUint32(4, Endian.little);
    if (count > 65535 || data.lengthInBytes != 8 + count * 28 + triangles * 6) {
      throw FormatException('Invalid $name mesh');
    }
    final start = data.offsetInBytes + 8;
    return PainMesh._(
      data.buffer.asFloat32List(start, count * 7),
      data.buffer.asUint16List(start + count * 28, triangles * 3),
    );
  }
}

// Numbers and colours stay fixed across forms, diary, replay and Insights.
extension AreaKey on PainLocation {
  Color get marker => const [
        Color(0xffffb000),
        Color(0xfffa4162),
        Color(0xff00d4ff),
        Color(0xffff76dd),
        Color(0xff89ed4a),
        Color(0xffaf87ff),
        Color(0xffff7434),
        Color(0xff16dfb4),
        Color(0xffffed60)
      ][index];
  Color get ink =>
      marker.computeLuminance() > .18 ? Colors.black : Colors.white;
  String get number => '${index + 1}';
}

// Shared camera maths keeps the tap targets attached to the mesh as it turns.
class PainCamera {
  PainCamera(this.size, double yaw, double tilt, double zoom)
      : c = math.cos(yaw),
        s = math.sin(yaw),
        ct = math.cos(tilt),
        st = math.sin(tilt),
        scale = math.min(size.width / 1.55, size.height / 1.69) * zoom;

  final Size size;
  final double c, s, ct, st, scale;
  double get centerX => size.width / 2;
  double get centerY => size.height * .51 + (scale - size.height / 1.69) * .19;

  Offset project(PainLocation p) => Offset(
        centerX + scale * (p.x * c - p.z * s),
        centerY - scale * ((p.y - .20) * ct - (p.x * s + p.z * c) * st),
      );

  bool visible(PainLocation p) {
    if (p == PainLocation.wholeHead) return false;
    if (p == PainLocation.crown) return true;
    if (p == PainLocation.neck) return c < -.25;
    if (p == PainLocation.leftTemple || p == PainLocation.rightTemple) {
      return p.x * s + .13 * c > .06;
    }
    return p.x * s + p.z * c > .10;
  }

  // A pin may need a short leader if two locations project onto each other.
  Map<PainLocation, Offset> pins(Iterable<PainLocation> areas) {
    final result = <PainLocation, Offset>{};
    for (final a in PainLocation.values.where(areas.contains)) {
      if (!visible(a) && a != PainLocation.wholeHead) continue;
      final p = a == PainLocation.wholeHead
          ? Offset(centerX, centerY - scale * .14)
          : project(a);
      Offset? best;
      double distance = double.infinity;
      for (int j = 0; j < 160; j++) {
        final v = p + Offset.fromDirection(j * 2.39996, 8 * math.sqrt(j));
        final x = v.dx.clamp(15.0, size.width - 15),
            y = v.dy.clamp(15.0, size.height - 15);
        final q = Offset(x, y);
        if (y < 51 && (x < 85 || x > size.width - 55)) continue;
        if (y > size.height - 105 && x > size.width - 55) continue;
        if (y > size.height - 55 && x < 55) continue;
        if (result.values.any((z) => (q - z).distance < 30)) continue;
        if ((q - p).distance < distance) {
          best = q;
          distance = (q - p).distance;
        }
        if (distance < .1) break;
      }
      if (best != null) result[a] = best;
    }
    return result;
  }

  PainLocation? hit(Offset position, Iterable<PainLocation> areas) {
    PainLocation? best;
    double nearest = 23;
    for (final area in areas.where(visible)) {
      final distance = (position - project(area)).distance;
      if (distance < nearest) {
        nearest = distance;
        best = area;
      }
    }
    return best;
  }
}

// Build a shade table once per view. During rotation we only do a lookup.
class ModelPalette {
  ModelPalette(Color background, Color surface, Color primary, bool light) {
    final dark = light ? Color.lerp(primary, Colors.black, .34)! : background;
    final bright = light ? surface : Color.lerp(primary, Colors.white, .72)!;
    head = _shades(dark, bright, light ? .35 : .11, light ? .96 : .77);
    brain = _shades(dark, bright, .02, .99);
  }

  late final Int32List head, brain;
  Int32List _shades(Color a, Color b, double start, double end) =>
      Int32List.fromList(List.generate(256, (i) {
        return Color.lerp(a, b, start + (end - start) * i / 255)!.toARGB32();
      }));
}

class PainModelPainter extends CustomPainter {
  PainModelPainter({
    required this.camera,
    required this.models,
    required this.palette,
    required this.accent,
    required this.strengths,
    required this.editable,
    required this.foreground,
    required this.background,
  });

  final PainCamera camera;
  final List<PainMesh> models;
  final ModelPalette palette;
  final Color accent, foreground, background;
  final Map<PainLocation, double> strengths;
  final bool editable;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    _surface(canvas, models.first, palette.head, false);
    // One translucent layer keeps overlapping brain triangles from building
    // up opacity, so the face and outer head remain visible for orientation.
    canvas.saveLayer(bounds, Paint()..color = const Color(0xDFFFFFFF));
    _surface(canvas, models.last, palette.brain, true);
    canvas.restore();
    final pins = camera.pins(strengths.keys);
    final points = <PainLocation, Offset>{};
    for (final area in PainLocation.values) {
      if (!pins.containsKey(area)) {
        if (editable && camera.visible(area)) {
          final point = camera.project(area);
          canvas.drawCircle(
              point, 5, Paint()..color = foreground.withValues(alpha: .75));
          canvas.drawCircle(point, 3.5, Paint()..color = background);
        }
        continue;
      }
      final weight = strengths[area]!.clamp(0.0, 1.0);
      final whole = area == PainLocation.wholeHead;
      final point = whole
          ? Offset(camera.centerX, camera.centerY - .14 * camera.scale)
          : camera.project(area);
      points[area] = point;
      final r = whole
          ? .66 * camera.scale
          : (30 + weight * 22) * (camera.scale / 160).clamp(.8, 1.35);
      final tint = area.marker;
      canvas.drawCircle(
          point,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              tint.withValues(alpha: whole ? .64 : .94),
              tint.withValues(alpha: whole ? .36 : .68),
              tint.withValues(alpha: 0)
            ], stops: const [
              0,
              .48,
              1
            ]).createShader(Rect.fromCircle(center: point, radius: r)));
    }
    for (final area in pins.keys) {
      final dot = points[area]!, pin = pins[area]!;
      if ((pin - dot).distance > 12) {
        canvas.drawLine(
            dot,
            pin,
            Paint()
              ..color = Colors.black
              ..strokeWidth = 4);
        canvas.drawLine(
            dot,
            pin,
            Paint()
              ..color = area.marker
              ..strokeWidth = 2);
        canvas.drawCircle(dot, 3, Paint()..color = area.marker);
      }
    }
    for (final area in pins.keys) {
      final center = pins[area]!;
      canvas.drawCircle(center, 14, Paint()..color = Colors.white);
      canvas.drawCircle(center, 12.5, Paint()..color = Colors.black);
      canvas.drawCircle(center, 10.5, Paint()..color = area.marker);
      final label = TextPainter(
          text: TextSpan(
              text: area.number,
              style: TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 14, color: area.ink)),
          textDirection: TextDirection.ltr)
        ..layout();
      label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
      label.dispose();
    }
    canvas.restore();
  }

  void _surface(Canvas canvas, PainMesh mesh, Int32List palette, bool brain) {
    final v = mesh.points, faces = mesh.faces;
    final count = v.length ~/ 7;
    final xy = Float32List(count * 2);
    final depth = Float32List(count);
    final colors = Int32List(count);
    final cam = camera;
    final c = cam.c, s = cam.s, ct = cam.ct, st = cam.st;
    final scale = cam.scale, cx = cam.centerX, cy = cam.centerY;
    for (int i = 0, j = 0; i < count; i++, j += 7) {
      final x = v[j], y = v[j + 1] - .20, z = v[j + 2];
      final rotatedZ = x * s + z * c;
      xy[2 * i] = cx + scale * (x * c - z * s);
      xy[2 * i + 1] = cy - scale * (y * ct - rotatedZ * st);
      depth[i] = rotatedZ * ct + y * st;

      // Rotate the normals as well. The light stays above the viewer's left.
      final nx = v[j + 3] * c - v[j + 5] * s;
      final nz = v[j + 3] * s + v[j + 5] * c;
      final ny = v[j + 4] * ct - nz * st;
      final facing = nz * ct + v[j + 4] * st;
      final diffuse = math.max(-.24, -.41 * nx + .61 * ny + .64 * facing);
      final rim = 1 - facing.abs();
      final shade =
          ((.23 + .72 * diffuse + .41 * rim * rim) * v[j + 6]).clamp(0.0, 1.0);
      final color = palette[(shade * 255).round()];
      final fade = brain
          ? ((y + .045 - .12 * math.max(0.0, c)) * 9).clamp(0.0, 1.0)
          : ((y + .72) * 5).clamp(0.0, 1.0);
      colors[i] = (color & 0xffffff) | ((fade * 255).round() << 24);
    }

    // Cull back-facing triangles. A small depth bucket sort lets Flutter draw
    // a complete mesh with one call even on devices without a 3D plugin.
    final bins = Int32List(512)..fillRange(0, 512, -1);
    final next = Int32List(faces.length ~/ 3);
    for (int j = 0; j < faces.length; j += 3) {
      final a = faces[j], b = faces[j + 1], d = faces[j + 2];
      final ax = xy[2 * a], ay = xy[2 * a + 1];
      final cross = (xy[2 * b] - ax) * (xy[2 * d + 1] - ay) -
          (xy[2 * d] - ax) * (xy[2 * b + 1] - ay);
      if (cross >= 0) continue;
      final bucket =
          (256 + 82 * (depth[a] + depth[b] + depth[d])).toInt().clamp(0, 511);
      next[j ~/ 3] = bins[bucket];
      bins[bucket] = j;
    }
    final indices = Uint16List(faces.length);
    int used = 0;
    for (final start in bins) {
      for (int j = start; j != -1; j = next[j ~/ 3]) {
        indices[used++] = faces[j];
        indices[used++] = faces[j + 1];
        indices[used++] = faces[j + 2];
      }
    }
    if (used == 0) return;
    final vertices = ui.Vertices.raw(ui.VertexMode.triangles, xy,
        colors: colors, indices: Uint16List.sublistView(indices, 0, used));
    canvas.drawVertices(vertices, BlendMode.srcOver, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(PainModelPainter old) =>
      camera != old.camera ||
      accent != old.accent ||
      palette != old.palette ||
      strengths != old.strengths ||
      editable != old.editable ||
      models != old.models;
}
