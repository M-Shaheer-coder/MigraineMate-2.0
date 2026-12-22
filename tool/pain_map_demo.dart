// Run with flutter run -d chrome -t tool/pain_map_demo.dart
// The demo only keeps sample choices in memory. It never connects to Firebase.
import 'package:flutter/material.dart';
import 'package:migraine_mate/core/theme/app_theme.dart';
import 'package:migraine_mate/features/pain_map/pain_location.dart';
import 'package:migraine_mate/features/pain_map/pain_map.dart';
import 'package:migraine_mate/widgets/glass_card.dart';

void main() => runApp(const MapDemo());

class MapDemo extends StatefulWidget {
  const MapDemo({super.key});

  @override
  State<MapDemo> createState() => _MapDemoState();
}

class _MapDemoState extends State<MapDemo> {
  int _severity = 8;
  Set<PainLocation> _areas = {PainLocation.leftTemple};

  @override
  Widget build(BuildContext context) {
    final light = ThemeController.comfortMode.value;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: light ? AppTheme.comfort : AppTheme.dark,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Migraine Mate'),
          actions: [
            IconButton(
              tooltip: 'Toggle Comfort Mode',
              icon: Icon(
                  light ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
              onPressed: () =>
                  setState(() => ThemeController.comfortMode.value = !light),
            ),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 550),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
                children: [
                  Row(children: [
                    Text(light ? 'Comfort Mode' : 'Oceanic Noir',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    const Text('Local preview'),
                  ]),
                  const SizedBox(height: 14),
                  GlassCard(
                    child: Column(children: [
                      PainMap(
                        locations: _areas,
                        severity: _severity,
                        onChanged: (areas) => setState(() => _areas = areas),
                      ),
                      const Divider(height: 25),
                      Row(children: [
                        const Text('Intensity',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        Expanded(
                            child: Slider(
                          value: _severity.toDouble(),
                          min: 1,
                          max: 10,
                          divisions: 9,
                          onChanged: (value) =>
                              setState(() => _severity = value.round()),
                        )),
                        Text('$_severity / 10'),
                      ]),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
