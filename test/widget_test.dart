import 'package:migraine_mate/services/search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:migraine_mate/services/records.dart';
import 'package:migraine_mate/screens/ai/ai_screen.dart';
import 'package:migraine_mate/screens/dashboard/dashboard_screen.dart';
import 'package:migraine_mate/screens/insights/insights_screen.dart';
import 'package:migraine_mate/screens/auth/login_screen.dart';
import 'package:migraine_mate/screens/auth/register_screen.dart';
import 'package:migraine_mate/screens/more/more_screen.dart';
import 'package:migraine_mate/screens/reports/pdf_export_screen.dart';
import 'package:migraine_mate/studio/editor.dart';
import 'package:migraine_mate/studio/style.dart';
import 'package:migraine_mate/studio/tools.dart';
import 'package:migraine_mate/core/theme/app_theme.dart';
import 'package:migraine_mate/widgets/migraine_calendar.dart';

void main() {
  final now = DateTime(2026, 12, 20);
  final rows = <Entry>[
    for (int i = 1; i <= 10; i++)
      {
        'date': DateTime(2026, i.isEven ? 11 : 12, i),
        'severity': i,
        'duration': '$i hours',
        'triggers': ['Stress'],
        'symptoms': ['Nausea'],
        'painLocations': ['leftTemple', 'rightEye']
      }
  ];
  test('Date range, follow-up severity and duration', () {
    final last = selectEpisodes(rows, 'last month', now);
    expect(last.rows.length, 5);
    expect(
        selectEpisodes(rows, 'Which of those were severe?', now, previous: last)
            .rows
            .length,
        2);
    expect(
        selectEpisodes(rows, 'pain above 7 lasting more than two hours', now)
            .rows
            .length,
        3);
    expect(selectEpisodes(rows, 'last five episodes', now).rows.length, 5);
    expect(selectEpisodes(rows, 'worst migraine', now).rows.single['severity'],
        10);
    expect(minutes('2 hr 30 min'), 150);
    expect(selectEpisodes([], 'today', now).answer, contains('No matching'));
  });
  test('Voice draft', () {
    final m =
        draft('Log a migraine pain seven for two hours left temple nausea');
    expect(m['painLocations'], ['leftTemple']);
    expect(m['severity'], 7);
    expect(m['duration'], '2 hours');
    expect(m['symptoms'], ['Nausea']);
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    studio.data = {...defaults, 'Motion': 0};
  });
  test('Theme round trip, limits and contrast', () async {
    final a = Studio();
    a.preset('Solar Flare');
    a.set('Accent', 0);
    a.set('Radius', 19);
    await Future<void>.delayed(Duration.zero);
    final b = Studio();
    await b.load();
    expect(b.i('Radius'), 19);
    expect(b.accent.computeLuminance(), greaterThanOrEqualTo(.52));
    b.apply({'Accent': 0xff0000, 'Font': 56, 'Scene': -4});
    expect(b.i('Font'), 2);
    expect(b.i('Scene'), 0);
    expect(() => b.apply({'wrong': true}), throwsFormatException);
  });
  test('Match calendar boundaries, exact severity, and local tags', () {
    expect(selectEpisodes(rows, 'severity 7', now).rows.single['severity'], 7);
    expect(selectEpisodes(rows, 'stress this month', now).rows.length, 5);
    expect(selectEpisodes(rows, 'right temple', now).rows, isEmpty);
    expect(
        selectEpisodes([
          {'date': DateTime(2025, 12, 31)}
        ], 'last month', DateTime(2026, 1, 1))
            .rows
            .length,
        1);
  });
  test('Automatic switching respects manual edits until next boundary',
      () async {
    final style = Studio()..scheduled = true;
    style.checkClock(DateTime(2026, 12, 21, 6, 59));
    expect(style.name, 'Night violet');
    style.checkClock(DateTime(2026, 12, 21, 7));
    expect(style.name, 'Liquid Ocean');
    style.preset('Sakura');
    style.checkClock(DateTime(2026, 12, 21, 18, 59));
    expect(style.name, 'Sakura');
    style.checkClock(DateTime(2026, 12, 21, 19));
    expect(style.name, 'Night violet');
    await Future<void>.delayed(Duration.zero);
  });
  test('Research results stay on Europe PMC', () {
    final found = Paper.parse(
        '{"resultList":{"result":[{"title":"<b>Example</b>","id":"101","source":"MED"},{"id":"no title"}]}}');
    expect(found.single.title, 'Example');
    expect(
        found.single.link.toString(), 'https://europepmc.org/article/MED/101');
    expect(Paper.parse('{"resultList":{}}'), isEmpty);
  });
  test('Follow-up suggestions filter the selected month', () {
    final nov = selectEpisodes(rows, 'last month', now);
    final matches =
        selectEpisodes(rows, 'Those with Stress', now, previous: nov);
    expect(matches.rows.length, 5);
    expect(matches.rows.every((e) => dateOf(e)!.month == 11), isTrue);
  });
  for (final w in [320, 360, 412]) {
    final pages = <String, Widget>{
      'home': DashboardScreen(sample: rows),
      'assistant': AiScreen(rows: rows),
      'studio': const ThemeStudio(),
      'login': const LoginScreen(),
      'register': const RegisterScreen(),
      'more': const MoreScreen(),
      'calendar':
          const SingleChildScrollView(child: MigraineCalendar(episodes: [])),
      'replay': Replay(rows),
      'reports': const PdfExportScreen(),
      'charts': InsightsScreen(sample: rows),
      'weather': const Weather(),
      'attack': const Attack()
    };
    for (final page in pages.entries) {
      testWidgets('$w ${page.key} layout', (tester) async {
        tester.view.physicalSize = Size(w.toDouble(), 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
            theme: w == 360
                ? AppTheme.dark.copyWith(
                    textTheme: AppTheme.dark.textTheme
                        .apply(fontFamily: "monospace", fontSizeFactor: 1.3))
                : w == 320
                    ? AppTheme.dark
                    : AppTheme.comfort,
            home: MediaQuery(
                data: MediaQueryData(
                    size: Size(w.toDouble(), 720),
                    textScaler: TextScaler.linear(w == 320
                        ? 1.3
                        : w == 360
                            ? 1.6
                            : 1)),
                child: Scaffold(body: page.value))));
        await tester.pump(const Duration(milliseconds: 500));
        if (page.key == 'assistant') {
          await tester.enterText(
              find.byType(TextField).first, 'worst migraine');
          await tester.tap(find.byTooltip('Send'));
          await tester.pump();
          await tester.pump();
          expect(find.text('3D replay'), findsOneWidget);
        }
        for (int i = 0; i < 10; i++) {
          final scroll = find.byType(Scrollable);
          if (scroll.evaluate().isEmpty) break;
          final pos = tester.state<ScrollableState>(scroll.first).position;
          if (pos.extentAfter < 1) break;
          pos.jumpTo(pos.pixels + pos.extentAfter.clamp(0, 490));
          await tester.pump(const Duration(milliseconds: 350));
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
