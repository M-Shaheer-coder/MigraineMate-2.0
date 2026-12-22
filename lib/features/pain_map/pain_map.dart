import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import 'pain_location.dart';
import 'pain_model.dart';
import '../../studio/style.dart';

// Use the same calm background as the rest of the app. Colour is secondary
// to the number and the selected labels, so the map also works without it.
Color painColor(BuildContext context, int severity) {
  final light = Theme.of(context).brightness == Brightness.light;
  if (severity <= 3) {
    return light ? const Color(0xFF39745B) : const Color(0xFF73D3B2);
  }
  if (severity <= 6) {
    return light ? const Color(0xFF886018) : const Color(0xFFF3CF83);
  }
  if (severity <= 8) {
    return light ? const Color(0xFFA04A22) : const Color(0xFFFFAA74);
  }
  return light ? const Color(0xFFA63747) : const Color(0xFFFF8592);
}

class PainMap extends StatefulWidget {
  const PainMap({
    super.key,
    required this.locations,
    required this.severity,
    this.onChanged,
    this.history,
    this.enabled = true,
  });

  final Set<PainLocation> locations;
  final int severity;
  final ValueChanged<Set<PainLocation>>? onChanged;
  final PainHistory? history;
  final bool enabled;

  @override
  State<PainMap> createState() => _PainMapState();
}

class _PainMapState extends State<PainMap> with TickerProviderStateMixin {
  late final AnimationController _turn;
  late final AnimationController _orbit;
  double _origin = 0;
  void _spin() {
    if (_orbit.isAnimating) {
      _orbit.stop();
    } else {
      _turn.stop();
      _origin = _yaw - _orbit.value * math.pi * 2;
      _orbit.repeat();
    }
    setState(() {});
  }

  late double _yaw, _tilt;
  double _start = 0, _end = 0, _startTilt = 0, _endTilt = 0, _zoom = 1;
  final _pointers = <int, Offset>{};
  double? _pinchStart;
  double _pinchZoom = 1;
  bool get _editing => widget.onChanged != null;
  bool get _history => widget.history != null;

  late ModelPalette _palette;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!studio.animate(context)) _orbit.stop();
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    // Rebuild the light and shadow colours only when inherited settings change.
    _palette = ModelPalette(
      light ? ComfortColors.elevatedSurface : AppColors.oceanicNoir,
      theme.colorScheme.surface,
      light ? theme.colorScheme.primary : studio.safe('Brain'),
      light,
    );
  }

  @override
  void initState() {
    super.initState();
    _orbit =
        AnimationController(vsync: this, duration: const Duration(seconds: 22))
          ..addListener(() {
            setState(() => _yaw = _origin + _orbit.value * math.pi * 2);
          });
    final first = widget.locations.firstOrNull;
    _yaw = first?.angle ?? .72;
    _tilt = first == PainLocation.crown ? .73 : .07;
    _turn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..addListener(() {
        final t = Curves.easeInOutCubic.transform(_turn.value);
        setState(() {
          _yaw = _start + t * (_end - _start);
          _tilt = _startTilt + t * (_endTilt - _startTilt);
        });
      });
  }

  @override
  void dispose() {
    _orbit.dispose();
    _turn.dispose();
    super.dispose();
  }

  void _focus(PainLocation? area) {
    _orbit.stop();
    _turn.stop();
    final target = area?.angle ?? .72;
    final delta = target - _yaw;
    _start = _yaw;
    // Take the shorter way around when going from one side to the other.
    _end = _yaw + math.atan2(math.sin(delta), math.cos(delta));
    _startTilt = _tilt;
    _endTilt = area == PainLocation.crown ? .73 : .07;
    setState(() => _zoom = 1);
    if (!studio.motion ||
        MediaQuery.disableAnimationsOf(context) ||
        Theme.of(context).brightness == Brightness.light) {
      setState(() {
        _yaw = _end;
        _tilt = _endTilt;
      });
    } else {
      _turn.forward(from: 0);
    }
  }

  void _select(PainLocation area) {
    if (!widget.enabled) return;
    if (!_editing || !widget.locations.contains(area)) _focus(area);
    widget.onChanged?.call(PainLocation.toggle(widget.locations, area));
  }

  void _track(PointerEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length != 2) return;
    final distance = (_pointers.values.first - _pointers.values.last).distance;
    if (_pinchStart == null) {
      _pinchStart = math.max(distance, 1);
      _pinchZoom = _zoom;
    }
    _setZoom(_pinchZoom * distance / _pinchStart!);
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    _pinchStart = null;
  }

  void _setZoom(double value) => setState(() => _zoom = value.clamp(.85, 1.36));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    final colors = theme.colorScheme;
    final muted = light ? ComfortColors.muted : AppColors.muted;
    final accent = _history
        ? (light ? ComfortColors.primary : AppColors.text)
        : painColor(context, widget.severity);
    final history = widget.history;
    final strengths = <PainLocation, double>{
      for (final area in widget.locations)
        area: history == null
            ? widget.severity / 10
            : (history.counts[area] ?? 0) / math.max(1, history.mapped),
    };
    final canvasColor =
        light ? ComfortColors.elevatedSurface : AppColors.oceanicNoir;
    final choices = _editing ? PainLocation.values : widget.locations.toList();

    Widget keyDot(PainLocation a) => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: a.marker,
            border: Border.all(color: Colors.black, width: 1.2)),
        child: Text(a.number,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w900, color: a.ink)));
    return AbsorbPointer(
      absorbing: !widget.enabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
              _editing
                  ? 'Where did it hurt?'
                  : _history
                      ? 'Pain by location'
                      : 'Your pain map',
              style: theme.textTheme.titleLarge),
          const SizedBox(height: 5),
          Text(
            _editing
                ? 'Optional • Use your own left and right.'
                : _history
                    ? 'Based on ${history!.mapped} ${history.mapped == 1 ? 'entry' : 'entries'} with a location. One entry can include several areas.'
                    : 'Match each numbered colour to its label. Tap a label to turn the model.',
            style:
                theme.textTheme.bodySmall?.copyWith(color: muted, height: 1.45),
          ),
          const SizedBox(height: 12),
          Container(
            key: const ValueKey('painViewport'),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outline),
              gradient: RadialGradient(radius: .86, colors: [
                Color.lerp(canvasColor, colors.primary, light ? .10 : .14)!,
                canvasColor,
              ]),
            ),
            child: LayoutBuilder(builder: (_, limits) {
              final size = Size(
                  limits.maxWidth, (limits.maxWidth * .93).clamp(230, 320));
              final camera = PainCamera(size, _yaw, _tilt, _zoom);
              return SizedBox.fromSize(
                size: size,
                child: Stack(fit: StackFit.expand, children: [
                  FutureBuilder<List<PainMesh>>(
                    future: PainMesh.models,
                    initialData: PainMesh.cached,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                            child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                              '3D view unavailable. The area labels below still work.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: muted)),
                        ));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return Listener(
                        onPointerDown: _track,
                        onPointerMove: _track,
                        onPointerUp: _release,
                        onPointerCancel: _release,
                        child: GestureDetector(
                          key: const ValueKey('painGesture'),
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onHorizontalDragStart: (_) {
                            _turn.stop();
                            _orbit.stop();
                          },
                          onHorizontalDragUpdate: (details) {
                            if (_pointers.length < 2) {
                              setState(() => _yaw -=
                                  details.delta.dx / camera.scale * 1.8);
                            }
                          },
                          onTapUp: (event) {
                            final pins = camera.pins(widget.locations);
                            final area = pins.keys
                                    .where((a) =>
                                        (pins[a]! - event.localPosition)
                                            .distance <
                                        14)
                                    .firstOrNull ??
                                camera.hit(event.localPosition, choices);
                            if (area != null) _select(area);
                          },
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: PainModelPainter(
                                camera: camera,
                                models: snapshot.data!,
                                palette: _palette,
                                strengths: strengths,
                                accent: accent,
                                editable: _editing,
                                foreground: colors.onSurface,
                                background: canvasColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: IgnorePointer(
                        child: Text(
                      _history || widget.severity == 0
                          ? '3D'
                          : '${widget.severity}/10',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, color: accent),
                    )),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      tooltip: 'Reset view',
                      onPressed: () => _focus(null),
                      icon: const Icon(Icons.restart_alt_rounded, size: 22),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Column(children: [
                      IconButton(
                          tooltip: 'Zoom in',
                          onPressed: _zoom >= 1.36
                              ? null
                              : () => _setZoom(_zoom + .15),
                          icon: const Icon(Icons.add_rounded, size: 21)),
                      IconButton(
                          tooltip: 'Zoom out',
                          onPressed:
                              _zoom <= .85 ? null : () => _setZoom(_zoom - .15),
                          icon: const Icon(Icons.remove_rounded, size: 21)),
                    ]),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: IconButton(
                      tooltip: 'Turn to the other side',
                      onPressed: () => _focus(camera.c > 0
                          ? PainLocation.back
                          : PainLocation.forehead),
                      icon: const Icon(Icons.threesixty_rounded, size: 24),
                    ),
                  ),
                ]),
              );
            }),
          ),
          if (!_editing && studio.animate(context))
            TextButton.icon(
                onPressed: _spin,
                icon:
                    Icon(_orbit.isAnimating ? Icons.pause : Icons.rotate_right),
                label: Text(
                    _orbit.isAnimating ? 'Pause rotation' : 'Rotate model')),
          const SizedBox(height: 9),
          Text(
              _editing
                  ? 'Drag to rotate. Tap all the areas that hurt.'
                  : 'Drag to rotate. Tap a label to see that area.',
              style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 5,
            children: [
              for (final area in choices)
                if (_editing)
                  FilterChip(
                    key: ValueKey('area-${area.name}'),
                    selected: widget.locations.contains(area),
                    showCheckmark: false,
                    avatar:
                        widget.locations.contains(area) ? keyDot(area) : null,
                    selectedColor:
                        area.marker.withValues(alpha: light ? .14 : .17),
                    backgroundColor: colors.surface,
                    labelStyle: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    side: BorderSide(
                        color: widget.locations.contains(area)
                            ? area.marker
                            : colors.outline),
                    label: Text(area.label),
                    onSelected: widget.enabled ? (_) => _select(area) : null,
                  )
                else
                  ActionChip(
                    avatar: keyDot(area),
                    onPressed: () => _focus(area),
                    backgroundColor: colors.surface,
                    labelStyle:
                        TextStyle(color: colors.onSurface, fontSize: 13),
                    label: Text(history == null
                        ? area.label
                        : '${area.label} · ${history.counts[area]}/${history.mapped}'),
                  ),
            ],
          ),
          if (_editing && widget.locations.isNotEmpty)
            Wrap(spacing: 6, children: [
              for (final a in widget.locations)
                ActionChip(
                    avatar: keyDot(a),
                    label: Text('View ${a.label}'),
                    onPressed: () => _focus(a))
            ]),
          if (_editing && widget.locations.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                _focus(null);
                widget.onChanged!({});
              },
              icon: const Icon(Icons.clear_all, size: 19),
              label: const Text('Clear locations'),
            ),
          const SizedBox(height: 4),
          Text(
              _history
                  ? 'Each number identifies a location. Larger glows show more frequent locations.'
                  : 'The markers show where you felt pain. They can’t locate its cause inside the brain.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(height: 1.4, color: muted)),
        ],
      ),
    );
  }
}

// Use the same read-only viewer in recent activity, diary and calendar.
class EpisodeMapLink extends StatelessWidget {
  const EpisodeMapLink(this.data, {super.key});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final areas = PainLocation.read(data);
    if (areas.isEmpty) return const SizedBox.shrink();
    final value = data['severity'];
    final severity =
        value is num && value.isFinite ? value.round().clamp(1, 10) : 5;
    return TextButton(
      style: TextButton.styleFrom(
          alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
      onPressed: () =>
          _showSheet(context, PainMap(locations: areas, severity: severity)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.view_in_ar_rounded,
            size: 18, color: painColor(context, severity)),
        const SizedBox(width: 6),
        Flexible(
            child:
                Text('3D map · ${areas.map((area) => area.label).join(', ')}')),
      ]),
    );
  }
}

class PainHistoryCard extends StatelessWidget {
  const PainHistoryCard(this.episodes, {super.key});
  final List<Map<String, dynamic>> episodes;

  @override
  Widget build(BuildContext context) {
    final history = PainHistory(episodes);
    if (history.mapped == 0) return const SizedBox.shrink();
    final ranked = history.ranked;
    final top = ranked.first;
    return GlassCard(
      onTap: () => _showSheet(
          context,
          PainMap(
            locations: ranked.toSet(),
            severity: 0,
            history: history,
          )),
      child: Row(children: [
        const Icon(Icons.view_in_ar_rounded, size: 26),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('3D pain history',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 5),
          Text(
              '${top.label} · ${history.counts[top]} of ${history.mapped} mapped ${history.mapped == 1 ? 'entry' : 'entries'}',
              style: Theme.of(context).textTheme.bodySmall),
        ])),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}

Future<void> _showSheet(BuildContext context, Widget content) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          content,
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              )),
        ]),
      ),
    ),
  );
}
