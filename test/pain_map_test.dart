import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:migraine_mate/core/theme/app_theme.dart';
import 'package:migraine_mate/features/pain_map/pain_location.dart';
import 'package:migraine_mate/features/pain_map/pain_map.dart';
import 'package:migraine_mate/features/pain_map/pain_model.dart';
import 'package:migraine_mate/screens/diary/add_episode_screen.dart';
import 'package:migraine_mate/services/data_service.dart';

// Keep every test local. We want to see exactly what we send to Firestore
// without creating personal records or needing a signed-in account.
class _MemoryStore extends Fake implements DataService {
  String? collection;
  String? id;
  Map<String, dynamic>? record;

  @override
  Future<void> add(String name, Map<String, dynamic> data) async {
    collection = name;
    record = data;
  }

  @override
  Future<void> update(
      String name, String docId, Map<String, dynamic> data) async {
    collection = name;
    id = docId;
    record = data;
  }
}

Future<void> prepare(WidgetTester tester,
    {bool light = false, double width = 410}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 860);
  ThemeController.comfortMode.value = light;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => ThemeController.comfortMode.value = false);
  await tester.runAsync(() async {
    await PainMesh.models;
  });
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 260,
        scrollable: find.byType(Scrollable).first);
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _entryForm(WidgetTester tester, _MemoryStore store,
    {Map<String, dynamic>? episode}) async {
  await prepare(tester, light: true);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.comfort,
    home: Builder(
        builder: (context) => Scaffold(
                body: TextButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AddEpisodeScreen(
                          episodeId: episode == null ? null : 'entry-7',
                          initialData: episode,
                          dataService: store))),
              child: const Text('Open form'),
            ))),
  ));
  await tester.tap(find.text('Open form'));
  await tester.pumpAndSettle();
}

void main() {
  test('Older entries, duplicate locations and unrelated fields are safe', () {
    expect(PainLocation.read({}), isEmpty);
    expect(PainLocation.read({'painLocations': 'leftTemple'}), isEmpty);
    final history = PainHistory([
      {},
      {
        'painLocations': ['leftTemple', 'neck', 'neck']
      },
      {
        'painLocations': ['leftTemple', 7, 'futureArea']
      },
    ]);
    expect(history.mapped, 2);
    expect(history.ranked.first, PainLocation.leftTemple);
    expect(history.counts[PainLocation.neck], 1);
    expect(history.counts[PainLocation.leftTemple], 2);
  });

  test(
      'Whole head and individual head areas are exclusive, neck is independent',
      () {
    final areas = PainLocation.toggle(
        {PainLocation.neck, PainLocation.back}, PainLocation.wholeHead);
    expect(areas, {PainLocation.neck, PainLocation.wholeHead});
    expect(PainLocation.toggle(areas, PainLocation.leftEye),
        {PainLocation.neck, PainLocation.leftEye});
  });

  test(
      'Patient left maps to screen right in front view and stays attached when rotated',
      () {
    final camera = PainCamera(const Size(330, 310), 0, .07, 1);
    expect(camera.project(PainLocation.leftTemple).dx,
        greaterThan(camera.centerX));
    expect(camera.visible(PainLocation.back), false);
    for (final area
        in PainLocation.values.where((a) => a != PainLocation.wholeHead)) {
      final view = PainCamera(const Size(330, 310), area.angle,
          area == PainLocation.crown ? .73 : .07, 1);
      expect(view.hit(view.project(area), PainLocation.values), area);
    }
  });

  testWidgets('Both 3D assets load with valid geometry', (tester) async {
    await prepare(tester);
    expect(PainMesh.cached, hasLength(2));
    for (final mesh in PainMesh.cached!) {
      expect(mesh.points.length, greaterThan(1000));
      expect(mesh.faces.every((i) => i < mesh.points.length ~/ 7), isTrue);
    }
  });

  for (final light in [true, false]) {
    testWidgets(
        'Map supports picking, turning, zoom and reset in ${light ? "Comfort" : "Oceanic"}',
        (tester) async {
      await prepare(tester, light: light, width: 320);
      Set<PainLocation> selection = {};
      await tester.pumpWidget(MaterialApp(
        theme: light ? AppTheme.comfort : AppTheme.dark,
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (_, set) => PainMap(
                        locations: selection,
                        severity: 7,
                        onChanged: (s) => set(() => selection = s))))),
      ));
      await tester.pumpAndSettle();
      final surface = find.byKey(const ValueKey('painGesture'));
      PainCamera camera() => (tester
              .widget<CustomPaint>(find.descendant(
                  of: surface, matching: find.byType(CustomPaint)))
              .painter! as PainModelPainter)
          .camera;
      final tap = tester.getTopLeft(surface) +
          camera().project(PainLocation.leftTemple);
      await tester.tapAt(tap);
      await tester.pumpAndSettle();
      expect(selection, {PainLocation.leftTemple});
      final angle = camera().s;
      await tester.drag(surface, const Offset(90, 0));
      await tester.pumpAndSettle();
      expect(camera().s, isNot(closeTo(angle, .01)));
      final scale = camera().scale;
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      expect(camera().scale, greaterThan(scale));
      await tester.tap(find.byTooltip('Reset view'));
      await tester.pumpAndSettle();
      expect(camera().scale, closeTo(scale, .01));
      await tester.tap(find.text('Back of head'));
      await tester.pump();
      if (light) expect(camera().c, closeTo(-1, .01));
      await tester.pumpAndSettle();
      expect(camera().c, closeTo(-1, .01));
      expect(selection, {PainLocation.leftTemple, PainLocation.back});
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('New form sends selected names and duration to episodes',
      (tester) async {
    final store = _MemoryStore();
    await _entryForm(tester, store);
    await tester.enterText(find.byType(TextField).first, "2 hours");
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final area = find.byKey(const ValueKey('area-leftTemple'));
    await reveal(tester, area);
    await tester.tap(area);
    await tester.pumpAndSettle();
    final save = find.text('Save entry');
    await reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.collection, 'episodes');
    expect(store.record?['duration'], '2 hours');
    expect(store.record?['painLocations'], ['leftTemple']);
    expect(store.record?['date'], isA<DateTime>());
    expect(store.record?['severity'], 5);
  });

  testWidgets(
      'Edit restores the map, then clears every saved point without changing date',
      (tester) async {
    final store = _MemoryStore();
    await _entryForm(tester, store, episode: {
      'painLocations': ['rightTemple', 'neck'],
      'severity': 8,
      'duration': '90 min',
      'notes': 'old note',
      'symptoms': ['Fatigue'],
    });
    expect(tester.widget<PainMap>(find.byType(PainMap)).locations,
        {PainLocation.rightTemple, PainLocation.neck});
    await reveal(tester, find.text('Clear locations'));
    await tester.tap(find.text('Clear locations'));
    await tester.pumpAndSettle();
    final save = find.text('Update entry');
    await reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.id, 'entry-7');
    expect(store.record?['painLocations'], isEmpty);
    expect(store.record?['severity'], 8);
    expect(store.record?['notes'], 'old note');
    expect(store.record?['symptoms'], ['Fatigue']);
    expect(store.record?.containsKey('date'), false);
  });

  testWidgets('History and saved views use the same read-only model',
      (tester) async {
    await prepare(tester);
    final data = {
      'painLocations': ['leftEye'],
      'severity': 4
    };
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
            body: Column(children: [
          EpisodeMapLink(data),
          PainHistoryCard([{}, data])
        ]))));
    await tester.tap(find.text('3D map · Behind left eye'));
    await tester.pumpAndSettle();
    expect(find.text('Your pain map'), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3D pain history'));
    await tester.pumpAndSettle();
    expect(find.text('Behind left eye · 1/1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
