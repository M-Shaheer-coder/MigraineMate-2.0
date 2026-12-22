import '../../features/steps/steps.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/data_service.dart';
import '../../services/records.dart';
import '../../studio/style.dart';
import '../../studio/motion.dart';
import '../../studio/routes.dart';
import '../../studio/tools.dart';
import '../../features/pain_map/pain_location.dart';
import '../../features/pain_map/pain_map.dart';
import '../../widgets/glass_card.dart';

const modules = [
  'Steps',
  'Overview',
  'Assistant',
  'Latest map',
  'Timeline',
  'Tools',
  'Check-in',
  'Milestones'
];

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onAssistant, this.sample});
  final VoidCallback? onAssistant;
  final List<Entry>? sample;
  @override
  State<DashboardScreen> createState() => _Dashboard();
}

class _Dashboard extends State<DashboardScreen> {
  List<String> order = [...modules];
  Set<String> hidden = {};
  bool editing = false;
  late final stream = widget.sample == null
      ? DataService()
          .watch('episodes')
          .map((s) => s.docs.map((d) => d.data()).toList())
      : Stream.value(widget.sample!);
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        order = {
          ...?(p.getStringList('modules')?.where(modules.contains)),
          ...modules
        }.toList();
        hidden = p.getStringList('hidden')?.toSet() ?? {};
      });
    });
  }

  void persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('modules', order);
    await p.setStringList('hidden', hidden.toList());
  }

  Widget action(String key) => OutlinedButton.icon(
      onPressed: () => go(context, key),
      icon: Icon(destinations[key]!.$1),
      label: Text(key));
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<Entry>>(
        stream: stream,
        builder: (context, s) {
          final rows = selectEpisodes(s.data ?? [], 'all', DateTime.now()).rows;
          final current = selectEpisodes(rows, 'this month', DateTime.now());
          final severity = rows.isEmpty ? 0 : score(rows.first);
          final dates = rows
              .map(dateOf)
              .whereType<DateTime>()
              .map(DateUtils.dateOnly)
              .toSet();
          Widget panel(String key) => switch (key) {
                'Steps' => StepScope.of(context) == null
                    ? const SizedBox.shrink()
                    : StepCard(tracker: StepScope.of(context)!),
                'Overview' => GlassCard(
                    onTap: () => go(context, 'Insights'),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              DateFormat('MMMM y')
                                  .format(DateTime.now())
                                  .toUpperCase(),
                              style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                  letterSpacing: 1.8)),
                          Text(
                              '${current.rows.length} episode${current.rows.length == 1 ? '' : 's'}',
                              style: theme.textTheme.displayLarge),
                          if (current.rows.isNotEmpty) ...[
                            Text(current.answer.split('\n').skip(1).join('\n')),
                            const SizedBox(height: 14),
                            for (final e in current.rows.take(4))
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(children: [
                                    Expanded(
                                        child: Text(DateFormat('d MMM')
                                            .format(dateOf(e)!))),
                                    Expanded(
                                        flex: 2,
                                        child: TweenAnimationBuilder<double>(
                                            duration: Duration(
                                                milliseconds:
                                                    studio.animate(context)
                                                        ? 600
                                                        : 0),
                                            tween: Tween(
                                                begin: 0, end: score(e) / 10),
                                            builder: (_, v, child) =>
                                                LinearProgressIndicator(
                                                    value: v,
                                                    color: painColor(
                                                        context, score(e)),
                                                    minHeight: 7,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6)))),
                                    const SizedBox(width: 8),
                                    Text('${score(e)}/10')
                                  ]))
                          ] else
                            const Text(
                                'Your monthly summary will appear after a log.'),
                          TextButton(
                              onPressed: () => go(context, 'Insights'),
                              child: const Text('Explore insights →'))
                        ])),
                'Assistant' => GlassCard(
                    onTap: widget.onAssistant,
                    child: Row(children: [
                      const SizedBox.square(dimension: 68, child: Orb()),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Ask your assistant',
                                style: theme.textTheme.titleMedium),
                            const Text('“Show my worst migraine”')
                          ])),
                      const Icon(Icons.mic_none)
                    ])),
                'Latest map' => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            rows.isEmpty
                                ? 'Explore the model'
                                : 'Latest • ${day(rows.first)}',
                            style: theme.textTheme.titleLarge),
                        const SizedBox(height: 8),
                        PainMap(
                            key: ValueKey(rows.firstOrNull?['date']),
                            locations: PainLocation.read(rows.firstOrNull),
                            severity: severity)
                      ]),
                'Timeline' => GlassCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Time Machine', style: theme.textTheme.titleLarge),
                        if (rows.isEmpty)
                          const Text(
                              'Add your first episode to start a timeline.'),
                        for (final e in rows.take(3))
                          ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(summary(e)),
                              onTap: () => open(context, Replay([e]))),
                        Wrap(spacing: 6, children: [
                          FilledButton.tonalIcon(
                              onPressed: rows.isEmpty
                                  ? null
                                  : () => open(context, Replay(rows)),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Replay all')),
                          action('Diary')
                        ])
                      ])),
                'Tools' => Wrap(spacing: 8, children: [
                    for (final k in [
                      'Theme Studio',
                      'Zen Space',
                      'Weather',
                      'Reports',
                      'Hydration',
                      'Medications',
                      'Emergency'
                    ])
                      action(k)
                  ]),
                'Check-in' => widget.sample != null
                    ? const SizedBox.shrink()
                    : const _Checkin(),
                _ => GlassCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Milestones', style: theme.textTheme.titleLarge),
                        Text('${dates.length} days with logs'),
                        Wrap(spacing: 6, children: [
                          for (final entry in {
                            'First entry': rows.isNotEmpty,
                            'Mapped pain': PainHistory(rows).mapped > 0,
                            'Seven log days': dates.length >= 7
                          }.entries)
                            Chip(
                                avatar: Icon(
                                    entry.value
                                        ? Icons.verified
                                        : Icons.lock_outline,
                                    size: 18),
                                label: Text(entry.key))
                        ])
                      ]))
              };
          return ListView(
              key: const PageStorageKey('overview'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
              children: [
                Row(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset('assets/mark.png', width: 50)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text('Migraine Mate',
                          style: theme.textTheme.titleLarge)),
                  IconButton(
                      onPressed: () => go(context, 'Theme Studio'),
                      tooltip: 'Theme Studio',
                      icon: const Icon(Icons.palette_outlined)),
                  IconButton(
                      onPressed: () => setState(() => editing = !editing),
                      tooltip: 'Edit dashboard',
                      icon: Icon(editing ? Icons.done : Icons.tune))
                ]),
                const SizedBox(height: 16),
                Wrap(spacing: 8, children: [
                  FilledButton.icon(
                      onPressed: () => go(context, 'Log episode'),
                      icon: const Icon(Icons.add),
                      label: const Text('Log episode')),
                  action('Quiet mode')
                ]),
                const SizedBox(height: 16),
                if (editing) ...[
                  const Text(
                      'Drag the handles to reorder. Tap an eye to hide or show a section.'),
                  ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: order.length,
                      buildDefaultDragHandles: false,
                      onReorderItem: (a, b) {
                        setState(() {
                          order.insert(b, order.removeAt(a));
                        });
                        persist();
                      },
                      itemBuilder: (c, i) {
                        final m = order[i];
                        return ListTile(
                            key: ValueKey(m),
                            title: Text(m),
                            leading: IconButton(
                                onPressed: () {
                                  setState(() {
                                    if (!hidden.remove(m)) hidden.add(m);
                                  });
                                  persist();
                                },
                                icon: Icon(hidden.contains(m)
                                    ? Icons.visibility_off
                                    : Icons.visibility)),
                            trailing: ReorderableDragStartListener(
                                index: i,
                                child: const Icon(Icons.drag_handle)));
                      }),
                  FilledButton(
                      onPressed: () => setState(() => editing = false),
                      child: const Text('Done'))
                ] else if (s.hasError)
                  const Text(
                      'Could not read your diary. Check your connection and sign-in.')
                else if (!s.hasData)
                  const LinearProgressIndicator()
                else
                  for (final k in order.where((k) => !hidden.contains(k)))
                    Padding(
                        key: ValueKey(k),
                        padding: const EdgeInsets.only(bottom: 16),
                        child: panel(k))
              ]);
        });
  }
}

class _Checkin extends StatefulWidget {
  const _Checkin();
  @override
  State<_Checkin> createState() => _CheckState();
}

class _CheckState extends State<_Checkin> {
  double sleep = 7, stress = 3;
  bool busy = false;
  Future<void> save() async {
    setState(() => busy = true);
    try {
      await DataService()
          .add('checkins', {'sleepHours': sleep, 'stress': stress.round()});
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Check-in recorded.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not save.')));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => GlassCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Daily check-in', style: Theme.of(context).textTheme.titleLarge),
        Text('Sleep • $sleep h'),
        Slider(
            value: sleep,
            max: 24,
            divisions: 48,
            onChanged: (v) => setState(() => sleep = v)),
        Text('Stress • ${stress.round()}/10'),
        Slider(
            value: stress,
            max: 10,
            divisions: 10,
            onChanged: (v) => setState(() => stress = v)),
        FilledButton(
            onPressed: busy ? null : save, child: const Text('Record check-in'))
      ]));
}
