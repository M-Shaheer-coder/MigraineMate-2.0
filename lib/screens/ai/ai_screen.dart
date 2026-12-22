import '../../services/assistant_router.dart';
import '../../features/steps/steps.dart';
import '../../services/search.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../services/ai_service.dart';
import '../../services/data_service.dart';
import '../../services/records.dart';
import '../../studio/motion.dart';
import '../../studio/style.dart';
import '../../studio/tools.dart';
import '../../studio/routes.dart';
import '../../core/theme/app_theme.dart';
import '../diary/add_episode_screen.dart';
import '../../widgets/glass_card.dart';

class AiScreen extends StatefulWidget {
  const AiScreen({super.key, this.rows, this.askOnline});
  final Future<String> Function(String)? askOnline;
  final List<Entry>? rows;
  @override
  State<AiScreen> createState() => _Assistant();
}

class _Assistant extends State<AiScreen> {
  late final String permissionKey =
      widget.rows != null ? 'auto.test' : 'auto.services.${DataService().uid}';
  final approved = <String>{};
  static const services = ['Online AI', 'Google search', 'Europe PMC'];
  final input = TextEditingController();
  final mic = SpeechToText();
  final speaker = FlutterTts();
  bool listening = false, busy = false, speak = false, talking = false;
  bool autoSend = false;
  double level = 0, rate = .48;
  String locale = 'en-US', name = 'Neura';
  String answer =
      'Type or speak, then tap Send. I’ll choose your diary, online AI, web search or studies. Your device may use online speech services.';
  String question = '';
  List<Paper> papers = [];
  Future<void> research(String query) async {
    try {
      final found = await Paper.find(query);
      if (!mounted) return;
      reply(
          query,
          found.isEmpty
              ? 'No research matches. Try fewer keywords.'
              : 'Europe PMC • ${found.length} research results. Tap a title to open its source.');
      setState(() => papers = found);
    } catch (_) {
      notice('Studies unavailable. Try typing “Search the web for” followed by your topic.');
    }
  }

  Selection? selection;
  final history = <(String, String)>[];
  final scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        approved.addAll(p.getStringList(permissionKey) ?? []);
        name = p.getString('bot') ?? name;
        rate = p.getDouble('rate') ?? rate;
        locale = p.getString('locale') ?? locale;
        speak = p.getBool('speak') ?? false;
        autoSend = p.getBool('autoSend') ?? false;
      });
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('bot', name);
    await p.setDouble('rate', rate);
    await p.setString('locale', locale);
    await p.setBool('speak', speak);
    await p.setBool('autoSend', autoSend);
  }

  @override
  void dispose() {
    if (mic.isListening) mic.cancel();
    if (talking) speaker.stop();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> read(String s) async {
    try {
      await speaker.stop();
      await speaker.setLanguage(locale);
      await speaker.setSpeechRate(rate);
      await speaker.awaitSpeakCompletion(true);
      if (!mounted) return;
      setState(() => talking = true);
      await speaker.speak(s);
    } catch (_) {
      notice('Speech output is unavailable.');
    }
    if (mounted) setState(() => talking = false);
  }

  void notice(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> listen() async {
    try {
      if (listening) {
        await mic.stop();
        if (mounted) setState(() => listening = false);
        return;
      }
      if (talking) await speaker.stop();
      final ok = await mic.initialize(onError: (e) {
        if (mounted) setState(() => listening = false);
        notice(
            'Voice input unavailable. Check microphone access and language.');
      }, onStatus: (s) {
        if (mounted) setState(() => listening = s == 'listening');
      });
      if (!mounted) return;
      if (!ok) {
        notice('Check microphone permission or type your question.');
        return;
      }
      await mic.listen(
          listenOptions: SpeechListenOptions(
              localeId: locale, listenFor: const Duration(seconds: 40)),
          onSoundLevelChange: (v) {
            if (mounted) setState(() => level = ((v + 5) / 15).clamp(0.0, 1.0));
          },
          onResult: (r) {
            if (!mounted) return;
            input.value = TextEditingValue(
                text: r.recognizedWords,
                selection:
                    TextSelection.collapsed(offset: r.recognizedWords.length));
            if (r.finalResult) {
              setState(() => listening = false);
              if (autoSend && ModalRoute.of(context)?.isCurrent == true) send();
            }
          });
    } catch (_) {
      notice('Use text input on this device.');
      if (mounted) setState(() => listening = false);
    }
  }

  Future<void> remember(String service, bool allow) async {
    if (!mounted) return;
    setState(() {
      if (allow) {
        approved.add(service);
      } else {
        approved.remove(service);
      }
    });
    final key = permissionKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, approved.toList());
  }

  Future<bool> consent(RequestPlan plan, String service) async {
    if (approved.contains(service) && !plan.review) return true;
    final decision = await showDialog<int>(
        context: context,
        builder: (c) => AlertDialog(
                scrollable: true,
                title: Text('Send to $service?'),
                content: Text(
                    "${plan.review ? 'This may contain personal information. Review before sharing.' : 'Only this message is shared. Remember allows future general requests to this service on this account and device.'}\n\n${plan.query}"),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, 0),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(c, 1),
                      child: const Text('Send once')),
                  if (!plan.review)
                    FilledButton(
                        onPressed: () => Navigator.pop(c, 2),
                        child: const Text('Send and remember')),
                ]));
    if (decision == 2) await remember(service, true);
    return decision == 1 || decision == 2;
  }

  Future<void> external(RequestPlan plan) async {
    final text = plan.query;
    if (text.isEmpty) {
      notice('Enter a topic first.');
      return;
    }
    final service = switch (plan.destination) {
      Destination.web => services[1],
      Destination.studies => services[2],
      _ => services[0]
    };
    if (!await consent(plan, service) || !mounted) return;
    setState(() => busy = true);
    try {
      if (plan.destination == Destination.studies) {
        await research(text);
        return;
      }
      final web = plan.destination == Destination.web;
      if (web) {
        try {
          if (!await launchUrl(
              Uri.https('www.google.com', '/search', {
                'q':
                    '$text (site:nhs.uk OR site:mayoclinic.org OR site:americanmigrainefoundation.org)'
              }),
              mode: LaunchMode.externalApplication)) {
            notice('Browser unavailable.');
          } else if (mounted) {
            input.clear();
          }
        } catch (_) {
          notice('Browser unavailable.');
        }
        return;
      }
      final result = await (widget.askOnline ?? AiService().ask)(text);
      reply(text, 'Online AI • For general information only.\n$result');
    } catch (_) {
      notice('Your AI service did not respond. Personal search still works.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void reply(String text, String result, {Selection? records}) {
    if (!mounted) return;
    setState(() {
      if (question.isNotEmpty) history.insert(0, (question, answer));
      question = text;
      answer = result;
      papers = [];
      selection = records;
      input.clear();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    if (speak) read(answer);
  }

  Future<List<Entry>> fetch(String key) async {
    if (widget.rows != null) return widget.rows!;
    final data = await DataService()
        .watch(key)
        .first
        .timeout(const Duration(seconds: 18));
    return data.docs.map((d) => d.data()).toList();
  }

  Future<void> send([String? prompt]) async {
    final text = prompt ?? input.text.trim();
    if (text.isEmpty || busy) return;
    FocusScope.of(context).unfocus();
    final plan = routeRequest(text, hasSelection: selection != null);
    if (plan.destination != Destination.local) {
      await external(plan);
      return;
    }
    final q = normalize(plan.query);
    bool has(String pattern) => RegExp(pattern).hasMatch(q);
    if (has('set hue|change hue')) {
      final hue = double.tryParse(RegExp(r'\d{1,3}').firstMatch(q)?[0] ?? '');
      if (hue != null && hue <= 360) {
        studio.set('Accent',
            HSVColor.fromAHSV(1, hue, .65, 1).toColor().toARGB32() & 0xffffff);
        reply(text, 'Accent hue set to ${hue.round()}°.');
      } else {
        reply(text, 'Choose a hue from 0 to 360.');
      }
      return;
    }
    if (has('comfort mode')) {
      await ThemeController.setComfortMode(!has('off|disable'));
      reply(text,
          'Comfort mode ${ThemeController.comfortMode.value ? 'on' : 'off'}.');
      return;
    }
    if (has('(stop|disable|enable|start|turn off|turn on) animations')) {
      studio.set('Motion', has('enable|start|turn on') ? 1 : 0);
      reply(text, 'Motion ${studio.motion ? 'on' : 'off'}.');
      return;
    }
    if (has('dim screen|reduce brightness|darken screen')) {
      studio.set('Background', 0);
      studio.set('Glow', 0);
      studio.set('Particles', 0);
      reply(text, 'Dimmed the app background.');
      return;
    }
    if (has('timer|attack mode|quiet mode')) {
      go(context, 'Quiet mode');
      return;
    }
    if (has(
        'log (a |an |my |new )?(episode|migraine)|i have a migraine|my pain is|new entry|pain level is|record (a |an )?(migraine|episode)|nauseous|hurts')) {
      final data = draft(q);
      input.clear();
      await open(context, AddEpisodeScreen(initialData: data));
      return;
    }
    if (has(r'\b(steps?|pedometer|step counter)\b')) {
      final tracker = StepScope.of(context);
      if (tracker == null || !tracker.ready) {
        notice('Steps are still loading.');
        return;
      }
      if (has('open|counter|pedometer')) {
        StepCard.show(context, tracker);
        return;
      }
      reply(
          text,
          has('week|7 days')
              ? 'Last 7 days • ${tracker.week} recorded steps'
              : has('yesterday')
                  ? 'Yesterday • ${tracker.count(tracker.daysAgo(1))} recorded steps'
                  : 'Today • ${tracker.today} of ${tracker.goal} steps. ${tracker.status}.');
      return;
    }
    final actions = <String, String>{
      'calendar': 'Calendar',
      'insights|analytics': 'Insights',
      'diary': 'Diary',
      'profile': 'Profile',
      'settings': 'Settings',
      'relax|zen': 'Zen Space',
      'theme studio|animation speed': 'Theme Studio',
      'contact|emergency': 'Emergency',
      'weather': 'Weather',
      'water|hydration': 'Hydration',
      'medications?': 'Medications',
      'reports': 'Reports'
    };
    if (has(r'^(open|go to|show me my|show my|where|launch|take me|change animation speed)') ||
        actions.containsKey(q)) {
      for (final a in actions.entries) {
        if (has(a.key)) {
          go(context, a.value);
          return;
        }
      }
    }
    if (has('theme|make everything|buttons|change.*colou?r')) {
      final key =
          palettes.keys.where((p) => q.contains(p.toLowerCase())).firstOrNull;
      const tones = {
        'purple': 'Night violet',
        'blue': 'Liquid Ocean',
        'pink': 'Sakura',
        'green': 'Cyber Matrix',
        'black': 'AMOLED Black',
        'orange': 'Solar Flare',
        'ocean': 'Liquid Ocean',
        'galaxy': 'Neural Galaxy'
      };
      final pick = key ??
          tones.entries.where((p) => q.contains(p.key)).firstOrNull?.value;
      if (pick == null) {
        go(context, 'Theme Studio');
        return;
      }
      await ThemeController.setComfortMode(false);
      if (!mounted) return;
      studio.preset(pick);
      if (has('cyan')) studio.set('Accent', 0x6aeaff);
      if (!has('episode|migraine|severe|report')) {
        reply(text, 'Applied $pick.');
        return;
      }
    }
    setState(() => busy = true);
    try {
      if (has('check.in|sleep hours|how much sleep|stress level')) {
        final checkins = await fetch('checkins');
        reply(
            text,
            checkins.isEmpty
                ? 'No check-ins recorded.'
                : checkins
                    .take(7)
                    .map((e) =>
                        '${day(e)} • ${e["sleepHours"]} h sleep • stress ${e["stress"]}/10')
                    .join('\n'));
        return;
      }
      if (has('medication|medicines')) {
        final meds = await fetch('medications');
        reply(
            text,
            meds.isEmpty
                ? 'No medications logged.'
                : meds.map((x) => x['name']).join(', '));
        return;
      }
      if (has('water|hydrat') && !has('dehydration')) {
        final water = await fetch('hydration');
        final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final ml = water
            .where((e) => e['dateKey'] == today)
            .fold<num>(0, (n, e) => n + ((e['amountMl'] as num?) ?? 0));
        reply(text, 'Water recorded today — $ml ml.');
        return;
      }
      final rows = await fetch('episodes');
      if (!mounted) return;
      final now = DateTime.now();
      final result = selectEpisodes(rows, q, now, previous: selection);
      if (has('compare')) {
        reply(text,
            '${selectEpisodes(rows, 'this month', now).answer}\n\n${selectEpisodes(rows, 'last month', now).answer}');
        return;
      }
      reply(text, result.answer, records: result);
      if (result.rows.isEmpty) return;
      if (has('brain|replay|time machine|highlight')) {
        await open(context, Replay(result.rows));
      }
      if (mounted && has('export|report|pdf')) {
        await report(context, result.rows);
      }
    } catch (_) {
      notice('Could not load records. Check your sign-in and connection.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = selection?.rows ?? [];
    return SafeArea(
        child: Column(children: [
      Expanded(
          child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
            Center(
                child: Text(name,
                    style: Theme.of(context).textTheme.headlineMedium)),
            Center(
                child: GestureDetector(
                    onTap: busy ? null : listen,
                    child: SizedBox.square(
                        dimension: 106,
                        child: Orb(
                            active: listening || busy || talking,
                            level: listening ? level : 0)))),
            Center(
                child: Text(listening
                    ? 'Listening…'
                    : busy
                        ? 'Working…'
                        : talking
                            ? 'Speaking…'
                            : 'Personal assistant')),
            const SizedBox(height: 12),
            GlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  if (question.isNotEmpty)
                    Text(question,
                        style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  SelectableText(answer, style: const TextStyle(height: 1.5)),
                  for (final paper in papers)
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(paper.title),
                        subtitle: Text('${paper.journal} • ${paper.year} ↗'),
                        onTap: () async {
                          try {
                            if (!await launchUrl(paper.link,
                                mode: LaunchMode.externalApplication)) {
                              notice('Could not open source.');
                            }
                          } catch (_) {
                            notice('Browser unavailable.');
                          }
                        }),
                  Wrap(children: [
                    IconButton(
                        tooltip: talking ? 'Stop' : 'Read aloud',
                        onPressed: () =>
                            talking ? speaker.stop() : read(answer),
                        icon: Icon(
                            talking ? Icons.stop : Icons.volume_up_outlined)),
                    if (rows.isNotEmpty) ...[
                      TextButton(
                          onPressed: () => open(context, Replay(rows)),
                          child: const Text('3D replay')),
                      TextButton(
                          onPressed: () => report(context, rows),
                          child: const Text('PDF'))
                    ]
                  ]),
                  if (rows.isNotEmpty)
                    ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text('Matches (${rows.length})'),
                        children: [
                          for (final e in rows)
                            ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(summary(e)),
                                subtitle: LinearProgressIndicator(
                                    value: score(e) / 10),
                                onTap: () => open(context, Replay([e])))
                        ])
                ])),
            const SizedBox(height: 12),
            Text('Related searches',
                style: Theme.of(context).textTheme.titleMedium),
            Wrap(spacing: 6, children: [
              for (final item in [
                if (rows.isNotEmpty) ...[
                  'Which of those were severe?',
                  'Replay them',
                  'Export them'
                ],
                if (rows.isNotEmpty)
                  for (final tag in frequencies(rows, 'triggers').keys.take(2))
                    'Those with $tag',
                'This month',
                'Last 5 episodes',
                'My worst migraine',
                'My triggers',
                'My check-ins',
                'Steps today',
                'Compare months',
                'Open insights',
                'Open Theme Studio',
                'Log a migraine'
              ])
                ActionChip(
                    label: Text(item),
                    onPressed: busy ? null : () => send(item))
            ]),
            ExpansionTile(title: const Text('Automatic sending'), children: [
              const Text(
                  'Remembered services can receive general questions automatically. Turn a service off to ask first. Diary records are never attached.'),
              for (final service in services)
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(service),
                    value: approved.contains(service),
                    onChanged: (b) => remember(service, b))
            ]),
            ExpansionTile(title: const Text('Voice preferences'), children: [
              TextFormField(
                  initialValue: name,
                  maxLength: 24,
                  decoration:
                      const InputDecoration(labelText: 'Assistant name'),
                  onFieldSubmitted: (v) {
                    if (v.trim().isNotEmpty) setState(() => name = v.trim());
                    save();
                  }),
              SwitchListTile(
                  title: const Text('Speak replies'),
                  value: speak,
                  onChanged: (b) {
                    setState(() => speak = b);
                    save();
                  }),
              Wrap(spacing: 8, children: [
                for (final l in ['en-US', 'en-GB', 'ur-PK'])
                  ChoiceChip(
                      label: Text(l),
                      selected: l == locale,
                      onSelected: (_) {
                        setState(() => locale = l);
                        save();
                      })
              ]),
              SwitchListTile(
                  title: const Text('Run voice commands automatically'),
                  subtitle: const Text(
                      'After the microphone stops. New entries still need your review.'),
                  value: autoSend,
                  onChanged: (v) {
                    setState(() => autoSend = v);
                    save();
                  }),
              const Text('Voice speed'),
              Slider(
                  min: .25,
                  max: .8,
                  value: rate,
                  onChanged: (v) => setState(() => rate = v),
                  onChangeEnd: (_) => save())
            ]),
            for (final msg in history)
              ExpansionTile(title: Text(msg.$1), children: [Text(msg.$2)])
          ])),
      Material(
          color: Theme.of(context).colorScheme.surface,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  IconButton(
                      tooltip: 'Dictate',
                      onPressed: busy ? null : listen,
                      icon:
                          Icon(listening ? Icons.stop_circle : Icons.mic_none)),
                  Expanded(
                      child: TextField(
                          controller: input,
                          readOnly: busy,
                          minLines: 1,
                          maxLines: 2,
                          textInputAction: TextInputAction.send,
                          onSubmitted: send,
                          decoration: const InputDecoration(
                              hintText: 'Ask anything', isDense: true))),
                  IconButton(
                      tooltip: 'Send',
                      onPressed: busy ? null : () => send(),
                      icon: const Icon(Icons.arrow_circle_up_rounded))
                ]),
              ])))
    ]));
  }
}
