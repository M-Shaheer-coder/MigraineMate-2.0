import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/glass_card.dart';

class StepTracker extends ChangeNotifier with WidgetsBindingObserver {
  StepTracker(this.uid, {this.clock = DateTime.now, this.events});
  final String uid;
  final DateTime Function() clock;
  final Stream<dynamic>? events;
  static const channel = EventChannel('mate/steps');
  SharedPreferences? _prefs;
  StreamSubscription<dynamic>? _sub;
  Timer? _rollover;
  bool enabled = false, closed = false;
  String mode = 'off';
  int goal = 6000;
  bool get ready => _prefs != null;
  bool get supported =>
      events != null ||
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);
  String get prefix => 'steps.$uid.';
  String key(DateTime d) => '$prefix${d.toIso8601String().split('T').first}';
  int count(DateTime d) => _prefs?.getInt(key(d)) ?? 0;
  int get today => count(clock());
  DateTime daysAgo(int n) {
    final d = clock();
    return DateTime(d.year, d.month, d.day - n);
  }

  int get week =>
      List.generate(7, (n) => count(daysAgo(n))).reduce((a, b) => a + b);
  String get status => switch (mode) {
        'counter' => 'Android step counter',
        'detector' => 'Android step detector',
        'estimate' => 'Motion estimate • may include other movement',
        'missing' => 'No sensor found. Enter steps manually.',
        'denied' =>
          'Allow Physical activity in Android settings, then try again.',
        'waiting' => 'Connecting to phone sensor…',
        'paused' => 'Paused while in background',
        'error' => 'Sensor unavailable. Try again or enter steps.',
        _ => supported
            ? 'Tracking off'
            : 'Manual entry • automatic tracking needs Android'
      };
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    if (closed) return;
    _prefs = prefs;
    goal = prefs.getInt('${prefix}goal') ?? 6000;
    enabled = supported && (prefs.getBool('${prefix}enabled') ?? false);
    WidgetsBinding.instance.addObserver(this);
    _rollover =
        Timer.periodic(const Duration(minutes: 1), (_) => notifyListeners());
    if (enabled) start();
    notifyListeners();
  }

  void setGoal(int n) {
    if (n <= 0 || n > 100000) return;
    goal = n;
    _prefs?.setInt('${prefix}goal', n);
    notifyListeners();
  }

  void setTotal(int n) {
    if (n < 0 || n > 1000000) return;
    _prefs?.setInt(key(clock()), n);
    notifyListeners();
  }

  void toggle(bool on) {
    enabled = on && supported;
    _prefs?.setBool('${prefix}enabled', enabled);
    if (enabled) {
      start();
    } else {
      stop();
      mode = 'off';
    }
    notifyListeners();
  }

  void start() {
    if (_sub != null || closed || !enabled) return;
    mode = 'waiting';
    _sub = (events ?? channel.receiveBroadcastStream()).listen((v) {
      if (closed || !enabled) return;
      if (v is String) {
        mode = v;
        notifyListeners();
      }
      if (v is int && v > 0) setTotal(today + v);
    }, onError: (Object e) {
      if (closed) return;
      toggle(false);
      mode = e is PlatformException ? e.code : 'error';
      notifyListeners();
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!enabled || closed) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      stop();
      mode = 'paused';
    }
    if (state == AppLifecycleState.resumed) start();
    notifyListeners();
  }

  @override
  void dispose() {
    closed = true;
    WidgetsBinding.instance.removeObserver(this);
    _rollover?.cancel();
    stop();
    super.dispose();
  }
}

class StepScope extends InheritedNotifier<StepTracker> {
  const StepScope(
      {super.key, required StepTracker tracker, required super.child})
      : super(notifier: tracker);
  static StepTracker? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StepScope>()?.notifier;
}

class StepCard extends StatelessWidget {
  const StepCard({super.key, required this.tracker, this.details = false});
  final StepTracker tracker;
  final bool details;
  static void show(BuildContext context, StepTracker tracker) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => StepsScreen(tracker)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: tracker,
      builder: (context, _) {
        final theme = Theme.of(context), steps = tracker.today;
        final fraction = (steps / tracker.goal).clamp(0.0, 1.0);
        return GlassCard(
            onTap: details ? null : () => show(context, tracker),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.directions_walk_rounded),
                const SizedBox(width: 8),
                Expanded(
                    child: Text('Steps today',
                        style: theme.textTheme.titleMedium)),
                if (!details) const Icon(Icons.chevron_right)
              ]),
              const SizedBox(height: 14),
              Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(NumberFormat.decimalPattern().format(steps),
                        style: theme.textTheme.headlineLarge),
                    Text('of ${tracker.goal} • ${(fraction * 100).floor()}%')
                  ]),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                  value: fraction,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(8)),
              const SizedBox(height: 12),
              Text(tracker.ready ? tracker.status : 'Loading steps…'),
              if (!details)
                TextButton(
                    onPressed: () => show(context, tracker),
                    child: Text(
                        tracker.enabled ? 'View activity' : 'Manage steps'))
            ]));
      });
}

class StepsScreen extends StatelessWidget {
  const StepsScreen(this.tracker, {super.key});
  final StepTracker tracker;
  Future<void> edit(BuildContext context, bool goal) async {
    int? v;
    final result = await showDialog<int>(
        context: context,
        builder: (c) => AlertDialog(
            scrollable: true,
            title: Text(goal ? 'Daily goal' : 'Correct today’s total'),
            content: Form(
                child: Builder(
                    builder: (form) =>
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          if (!goal)
                            const Text(
                                'This replaces today’s count. New steps will be added to it.'),
                          TextFormField(
                              initialValue:
                                  (goal ? tracker.goal : tracker.today)
                                      .toString(),
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration:
                                  const InputDecoration(labelText: 'Steps'),
                              validator: (raw) {
                                v = int.tryParse(raw ?? '');
                                if (v == null ||
                                    v! < (goal ? 1 : 0) ||
                                    v! > (goal ? 100000 : 1000000)) {
                                  return goal
                                      ? 'Enter 1 to 100000'
                                      : 'Enter 0 to 1000000';
                                }
                                return null;
                              }),
                          const SizedBox(height: 16),
                          Wrap(children: [
                            TextButton(
                                onPressed: () => Navigator.pop(c),
                                child: const Text('Cancel')),
                            FilledButton(
                                onPressed: () {
                                  if (Form.of(form).validate()) {
                                    Navigator.pop(c, v);
                                  }
                                },
                                child: const Text('Save'))
                          ])
                        ])))));
    if (result == null || tracker.closed) return;
    if (goal) {
      tracker.setGoal(result);
    } else {
      tracker.setTotal(result);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Step counter')),
      body: SafeArea(
          child: ListenableBuilder(
              listenable: tracker,
              builder: (context, _) {
                return ListView(padding: const EdgeInsets.all(16), children: [
                  StepCard(tracker: tracker, details: true),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Count while the app is open'),
                      value: tracker.enabled,
                      onChanged: tracker.ready && tracker.supported
                          ? tracker.toggle
                          : null),
                  const Text(
                      'Tracking pauses in the background and when the screen locks. Your totals stay on this device for your account. Each day starts at midnight.'),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    OutlinedButton(
                        onPressed:
                            tracker.ready ? () => edit(context, false) : null,
                        child: const Text('Set today’s total')),
                    OutlinedButton(
                        onPressed:
                            tracker.ready ? () => edit(context, true) : null,
                        child: const Text('Change goal'))
                  ]),
                  const SizedBox(height: 18),
                  GlassCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Last 7 days',
                            style: Theme.of(context).textTheme.titleLarge),
                        Text('${tracker.week} recorded steps'),
                        for (int n = 0; n < 7; n++)
                          Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Column(children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(DateFormat('EEE, d MMM')
                                          .format(tracker.daysAgo(n)))),
                                  Text('${tracker.count(tracker.daysAgo(n))}')
                                ]),
                                const SizedBox(height: 5),
                                LinearProgressIndicator(
                                    value: (tracker.count(tracker.daysAgo(n)) /
                                            tracker.goal)
                                        .clamp(0.0, 1.0))
                              ]))
                      ])),
                  const SizedBox(height: 12),
                  const Text(
                      'Zero may mean tracking was off. Motion estimates are approximate. The initial goal of 6,000 is adjustable.')
                ]);
              })));
}
