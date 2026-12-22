import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:migraine_mate/services/assistant_router.dart';
import 'package:migraine_mate/screens/ai/ai_screen.dart';
import 'package:migraine_mate/studio/style.dart';

void main() {
  test('Private diary and commands take precedence over online search', () {
    for (final q in [
      'Search my diary for migraine',
      'How many migraines did I have this month?',
      'My triggers',
      'Open Theme Studio',
      'Steps today',
      'My medications',
      'Which of those were severe?',
      'Those with Stress',
      'Log a migraine',
      'Show last five episodes',
      'Find studies in my diary',
      'Replay them'
    ]) {
      expect(routeRequest(q, hasSelection: true).destination, Destination.local,
          reason: q);
    }
  });
  test(
      'General questions, study requests and web links go to distinct destinations',
      () {
    for (final q in [
      'What is migraine?',
      'What causes migraines?',
      'How does sleep affect migraine?',
      'hello',
      'Can dehydration trigger migraine?'
    ]) {
      expect(routeRequest(q).destination, Destination.ai, reason: q);
    }
    expect(routeRequest('Find studies on migraine').destination,
        Destination.studies);
    expect(routeRequest('Latest clinical trials on migraine').destination,
        Destination.studies);
    expect(routeRequest('Search the web for migraine').destination,
        Destination.web);
    expect(routeRequest('Hey Neura, look up migraine').query, 'migraine');
    expect(routeRequest('Can I drink coffee?').review, true);
  });
  testWidgets(
      'One Send button, remembered permission, personal review and local diary',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    studio.data = {...defaults, 'Motion': 0};
    final sent = <String>[];
    Widget screen() => MaterialApp(
        home: Scaffold(
            body: AiScreen(
                rows: const [],
                askOnline: (q) async {
                  sent.add(q);
                  return 'test response';
                })));
    Future<void> ask(String s) async {
      await t.enterText(find.byType(TextField).first, s);
      await t.tap(find.byTooltip('Send'));
      await t.pumpAndSettle();
    }

    await t.pumpWidget(screen());
    await t.pumpAndSettle();
    expect(find.text('Web search'), findsNothing);
    await ask('What is a migraine?');
    expect(sent, isEmpty);
    await t.tap(find.text('Send and remember'));
    await t.pumpAndSettle();
    expect(sent, ['What is a migraine?']);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(screen());
    await t.pumpAndSettle();
    await ask('Explain migraine aura');
    expect(sent.length, 2);
    await ask('My worst migraine');
    expect(sent.length, 2);
    expect(find.textContaining('No matching episodes'), findsOneWidget);
    await ask('Can I drink coffee?');
    expect(find.text('Send once'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(sent.length, 2);
  });
}
