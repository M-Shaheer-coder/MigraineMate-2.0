import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../services/records.dart';
import '../services/data_service.dart';
import '../services/report_service.dart';
import '../features/pain_map/pain_map.dart';
import '../features/pain_map/pain_location.dart';
import '../screens/diary/add_episode_screen.dart';
import '../screens/emergency/emergency_contact_screen.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass_card.dart';
import 'style.dart';
import 'motion.dart';

Future<T?> open<T>(BuildContext c, Widget page) =>
    Navigator.push<T>(c, MaterialPageRoute(builder: (_) => page));
Widget framed(String name, Widget body) => Scaffold(
    appBar: AppBar(title: Text(name)),
    body: AuroraBackground(child: SafeArea(child: body)));
Future<void> report(BuildContext c, List<Entry> rows) async {
  try {
    await ReportService().createEpisodeReport(rows);
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(
          const SnackBar(content: Text('Could not create the report.')));
    }
  }
}

class Replay extends StatefulWidget {
  final List<Entry> rows;
  const Replay(this.rows, {super.key});
  @override
  State<Replay> createState() => _ReplayState();
}

class _ReplayState extends State<Replay> {
  late final items = widget.rows.reversed.toList();
  Timer? timer;
  int index = 0;
  int speed = 1;
  void stop() {
    timer?.cancel();
    timer = null;
  }

  void play() {
    stop();
    if (index == items.length - 1) index = 0;
    timer = Timer.periodic(Duration(milliseconds: 3000 ~/ speed), (_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      setState(() {
        index++;
        if (index >= items.length - 1) stop();
      });
    });
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return framed(
          'Time Machine', const Center(child: Text('No entries to replay.')));
    }
    final e = items[index];
    return framed(
        'Time Machine',
        ListView(padding: const EdgeInsets.all(16), children: [
          Text('ENTRY  ${index + 1} / ${items.length}',
              style: Theme.of(context).textTheme.labelLarge),
          Text(summary(e), style: Theme.of(context).textTheme.titleLarge),
          if (items.length > 1) ...[
            Slider(
                value: index.toDouble(),
                max: items.length - 1.0,
                divisions: items.length - 1,
                onChanged: (v) => setState(() {
                      stop();
                      index = v.round();
                    })),
            Wrap(alignment: WrapAlignment.center, children: [
              IconButton(
                  tooltip: 'Previous',
                  onPressed: index == 0
                      ? null
                      : () => setState(() {
                            stop();
                            index--;
                          }),
                  icon: const Icon(Icons.skip_previous)),
              FilledButton.icon(
                  onPressed: () => setState(() {
                        if (timer == null) {
                          play();
                        } else {
                          stop();
                        }
                      }),
                  icon: Icon(timer == null ? Icons.play_arrow : Icons.pause),
                  label: Text(timer == null ? 'Play' : 'Pause')),
              IconButton(
                  tooltip: 'Next',
                  onPressed: index == items.length - 1
                      ? null
                      : () => setState(() {
                            stop();
                            index++;
                          }),
                  icon: const Icon(Icons.skip_next)),
              TextButton(
                  onPressed: () => setState(() {
                        speed = speed % 3 + 1;
                        if (timer != null) play();
                      }),
                  child: Text('$speed×'))
            ])
          ],
          PainMap(
              key: ValueKey(index),
              locations: PainLocation.read(e),
              severity: score(e)),
          if (PainLocation.read(e).isEmpty)
            const Text('No pain location was recorded.'),
          for (final k in ['triggers', 'symptoms', 'notes'])
            if (e[k] != null &&
                e[k].toString().isNotEmpty &&
                e[k].toString() != '[]')
              ListTile(
                  title: Text(k.toUpperCase()),
                  subtitle: Text(
                      k == 'notes' ? e[k].toString() : tags(e, k).join(', '))),
          OutlinedButton(
              onPressed: () => report(context, widget.rows),
              child: const Text('Export these entries'))
        ]));
  }
}

class Attack extends StatefulWidget {
  const Attack({super.key});
  @override
  State<Attack> createState() => _AttackState();
}

class _AttackState extends State<Attack> {
  final watch = Stopwatch()..start();
  late final Timer t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    t.cancel();
    watch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData.dark(),
      child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.black, title: const Text('Quiet mode')),
          body: ListView(padding: const EdgeInsets.all(22), children: [
            const Text('Time since starting this timer'),
            Text(watch.elapsed.toString().split('.').first,
                style: const TextStyle(fontSize: 34)),
            OutlinedButton(
                onPressed: () => setState(() {
                      if (watch.isRunning) {
                        watch.stop();
                      } else {
                        watch.start();
                      }
                    }),
                child: Text(watch.isRunning ? 'Pause' : 'Resume')),
            const SizedBox(height: 24),
            FilledButton(
                onPressed: () => open(
                    context,
                    AddEpisodeScreen(initialData: {
                      'duration': '${math.max(1, watch.elapsed.inMinutes)} min'
                    })),
                child: const Text('Review and log episode')),
            const SizedBox(height: 12),
            OutlinedButton(
                onPressed: () => open(
                    context, framed('Contact', const EmergencyContactScreen())),
                child: const Text('Emergency contact')),
            const Text('The timer ends when you leave this screen.')
          ])));
}

class Zen extends StatefulWidget {
  const Zen({super.key});
  @override
  State<Zen> createState() => _ZenState();
}

class _ZenState extends State<Zen> {
  final audio = AudioPlayer();
  String sound = 'ocean';
  int left = 180;
  double volume = .3;
  Timer? tick;
  bool playing = false;
  void stop() {
    tick?.cancel();
    tick = null;
    audio.stop();
    playing = false;
  }

  Future<void> listen() async {
    try {
      await audio.setReleaseMode(ReleaseMode.loop);
      await audio.setVolume(volume);
      await audio.play(AssetSource('ambient/$sound.mp3'));
      if (mounted) setState(() => playing = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Audio unavailable.')));
      }
    }
  }

  @override
  void dispose() {
    tick?.cancel();
    audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => framed(
      'Zen Space',
      ListView(padding: const EdgeInsets.all(22), children: [
        Center(
            child: Text(
                '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
                style: Theme.of(context).textTheme.headlineLarge)),
        SizedBox(
            height: 220,
            child: Center(
                child: AnimatedScale(
                    scale: studio.animate(context) && tick != null
                        ? 1.1 + .4 * math.cos(left * math.pi / 4)
                        : 1,
                    duration: const Duration(seconds: 1),
                    child: const Orb()))),
        Center(
            child: Text(tick == null
                ? 'Choose a session'
                : left % 8 > 4 || left % 8 == 0
                    ? 'Breathe out'
                    : 'Breathe in')),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          for (final m in [1, 3, 5, 10])
            ActionChip(
                label: Text('$m min'),
                onPressed: () => setState(() {
                      stop();
                      left = m * 60;
                    }))
        ]),
        FilledButton(
            onPressed: () => setState(() {
                  if (tick != null) {
                    stop();
                    return;
                  }
                  if (left == 0) left = 180;
                  tick = Timer.periodic(
                      const Duration(seconds: 1),
                      (_) => setState(() {
                            if (--left <= 0) stop();
                          }));
                }),
            child: Text(tick == null ? 'Start' : 'Pause')),
        const Divider(height: 32),
        const Text('Ambient sound'),
        Wrap(spacing: 8, children: [
          for (final k in ['ocean', 'rain', 'fire'])
            ChoiceChip(
                label: Text(k),
                selected: sound == k,
                onSelected: (_) {
                  setState(() => sound = k);
                  if (playing) listen();
                })
        ]),
        Slider(
            value: volume,
            onChanged: (v) {
              setState(() => volume = v);
              audio.setVolume(v);
            }),
        OutlinedButton(
            onPressed: () async {
              if (playing) {
                await audio.stop();
                if (mounted) setState(() => playing = false);
              } else {
                await listen();
              }
            },
            child: Text(playing ? 'Mute' : 'Play audio'))
      ]));
}

class Weather extends StatefulWidget {
  const Weather({super.key});
  @override
  State<Weather> createState() => _WeatherState();
}

class _WeatherState extends State<Weather> {
  String result =
      'Only the city name and coordinates go to Open-Meteo. Dates and records stay in the app.';
  bool busy = false;
  Future<dynamic> get(Uri uri) async {
    final r = await http.get(uri).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw Exception();
    return jsonDecode(r.body);
  }

  Future<void> search(String city) async {
    if (busy || city.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      final places = await get(Uri.https('geocoding-api.open-meteo.com',
          '/v1/search', {'name': city.trim(), 'count': '1'}));
      final p = places['results'][0];
      final r = await get(Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${p['latitude']}',
        'longitude': '${p['longitude']}',
        'current': 'temperature_2m,relative_humidity_2m,surface_pressure',
        'daily': 'precipitation_sum',
        'timezone': 'auto',
        'past_days': '30',
        'forecast_days': '1'
      }));
      final now = r['current'], d = r['daily'];
      final rows = await DataService()
          .watch('episodes')
          .first
          .timeout(const Duration(seconds: 12));
      final wet = <String>{}, dry = <String>{};
      for (final doc in rows.docs) {
        final when = dateOf(doc.data());
        if (when == null) continue;
        final k = DateFormat('yyyy-MM-dd').format(when);
        final i = (d['time'] as List).indexOf(k);
        if (i >= 0 && d['precipitation_sum'][i] is num) {
          (d['precipitation_sum'][i] > 0 ? wet : dry).add(k);
        }
      }
      result =
          "${p['name']}, ${p['country']}\n\n${now['temperature_2m']} °C   •   ${now['relative_humidity_2m']}% humidity\n${now['surface_pressure']} hPa\n\nPast 30 days and today\n${wet.length} logged episode days with precipitation, ${dry.length} without. Assumes this city for all dates. This comparison cannot establish a cause.\n\nWeather by Open-Meteo";
    } catch (_) {
      result =
          'Could not load the city, weather or logs. Check the city spelling and connection.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => framed(
      'Weather & logs',
      ListView(padding: const EdgeInsets.all(20), children: [
        TextField(
            onSubmitted: search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
                labelText: 'City', prefixIcon: Icon(Icons.search))),
        const SizedBox(height: 18),
        if (busy) const LinearProgressIndicator(),
        GlassCard(child: Text(result, style: const TextStyle(height: 1.5)))
      ]));
}
