import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:migraine_mate/features/pain_map/pain_location.dart';
import 'package:migraine_mate/features/pain_map/pain_model.dart';
import 'package:migraine_mate/features/steps/steps.dart';
import 'package:migraine_mate/core/theme/app_theme.dart';
import 'package:migraine_mate/screens/ai/ai_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Nine unique colours and numbers, readable pin digits', () {
    expect(PainLocation.values.map((a) => a.marker).toSet().length, 9);
    expect(PainLocation.values.map((a) => a.number).toSet().length, 9);
    for (final a in PainLocation.values) {
      final x = a.marker.computeLuminance(), y = a.ink.computeLuminance();
      expect((max(x, y) + .05) / (min(x, y) + .05), greaterThan(4.5));
    }
  });
  test(
      'Visible markers have space through a full rotation at three zoom levels',
      () {
    for (final scale in [.85, 1.0, 1.36]) {
      for (int i = 0; i < 36; i++) {
        final camera =
            PainCamera(const Size(214, 230), i * pi / 18, .07, scale);
        final pins = camera.pins(PainLocation.values);
        expect(
            pins.length, PainLocation.values.where(camera.visible).length + 1);
        for (final e in pins.entries) {
          expect(e.value.dx, inInclusiveRange(14, 200));
          expect(e.value.dy, inInclusiveRange(14, 216));
          for (final other in pins.entries.where((p) => p.key != e.key)) {
            expect(
                (other.value - e.value).distance, greaterThanOrEqualTo(29.99));
          }
        }
      }
    }
  });
  test(
      'Session events, background pause, midnight, persistence and separate accounts',
      () async {
    final source = StreamController<dynamic>.broadcast(sync: true);
    var time = DateTime(2026, 12, 21, 23, 59);
    StepTracker make(String user) =>
        StepTracker(user, clock: () => time, events: source.stream);
    final a = make('one');
    await a.init();
    a.toggle(true);
    source.add('counter');
    source.add(23);
    source.add(-2);
    expect(a.today, 23);
    a.didChangeAppLifecycleState(AppLifecycleState.paused);
    source.add(10);
    expect(a.today, 23);
    a.didChangeAppLifecycleState(AppLifecycleState.resumed);
    source.add(4);
    expect(a.today, 27);
    time = DateTime(2026, 12, 22);
    expect(a.today, 0);
    source.add(6);
    expect(a.week, 33);
    a.setGoal(7000);
    a.setTotal(12);
    a.dispose();
    final b = make('two');
    await b.init();
    expect(b.week, 0);
    expect(b.enabled, false);
    b.dispose();
    final c = make('one');
    await c.init();
    expect(c.goal, 7000);
    expect(c.week, 39);
    expect(c.today, 12);
    c.dispose();
    await source.close();
  });
  test('Denied permission leaves manual entry available', () async {
    final events = StreamController<dynamic>.broadcast(sync: true);
    final a = StepTracker('test', events: events.stream);
    await a.init();
    a.toggle(true);
    events.addError(PlatformException(code: 'denied'));
    expect(a.enabled, false);
    expect(a.mode, 'denied');
    a.setTotal(28);
    expect(a.today, 28);
    a.dispose();
    await events.close();
  });
  testWidgets('Narrow screen accepts manually recorded totals and goals',
      (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final tracker = StepTracker('layout');
    await tracker.init();
    addTearDown(tracker.dispose);
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: StepsScreen(tracker))));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -500));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Set today’s total'));
    await t.pumpAndSettle();
    await t.tap(find.text('Set today’s total'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '987');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(tracker.today, 987);
    await t.ensureVisible(find.text('Change goal'));
    await t.pumpAndSettle();
    await t.tap(find.text('Change goal'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '9000');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(tracker.goal, 9000);
    expect(t.takeException(), isNull);
  });
  testWidgets('Assistant uses the local step count', (t) async {
    final tracker = StepTracker('assistant');
    await tracker.init();
    addTearDown(tracker.dispose);
    tracker.setTotal(1234);
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body:
                StepScope(tracker: tracker, child: const AiScreen(rows: [])))));
    await t.pump();
    await t.enterText(find.byType(TextField).first, 'My steps today');
    await t.tap(find.byTooltip('Send'));
    await t.pump();
    expect(find.textContaining('1234 of 6000'), findsOneWidget);
  });
}
