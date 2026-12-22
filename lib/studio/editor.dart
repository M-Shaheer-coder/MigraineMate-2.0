import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme/app_theme.dart';
import '../services/data_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/aurora_background.dart';
import 'style.dart';

class ThemeStudio extends StatefulWidget {
  const ThemeStudio({super.key});
  @override
  State<ThemeStudio> createState() => _Editor();
}

class _Editor extends State<ThemeStudio> {
  String part = 'Accent';
  final entry = TextEditingController();
  @override
  void dispose() {
    entry.dispose();
    super.dispose();
  }

  void note(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> change(String key) async {
    if (ThemeController.comfortMode.value) {
      await ThemeController.setComfortMode(false);
    }
    studio.preset(key);
  }

  Future<void> sync(bool upload) async {
    try {
      final service = DataService();
      if (upload) {
        await service.updateProfile({'customLook': studio.data});
        note('Saved to your account.');
      } else {
        final d = await service.getProfile();
        studio.apply(d?['customLook']);
        note('Account theme applied.');
      }
    } catch (_) {
      note('No theme available or connection unavailable.');
    }
  }

  void read(String? s) {
    if (s == null) return;
    try {
      studio.apply(jsonDecode(s));
      note('Theme applied.');
    } catch (_) {
      note('Invalid theme.');
    }
  }

  Future<void> pick({bool wallpaper = false}) async {
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 800,
          maxHeight: 1200,
          imageQuality: 75);
      if (file == null) return;
      if (wallpaper) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 1500000) {
          note('Choose a smaller image.');
          return;
        }
        await studio.setWallpaper(bytes);
        return;
      }
      final codec = await ui.instantiateImageCodec(await file.readAsBytes(),
          targetWidth: 12, targetHeight: 12);
      final img = (await codec.getNextFrame()).image;
      final b = (await img.toByteData())!;
      final colors = [
        for (int j = 0; j < b.lengthInBytes; j += 4)
          HSVColor.fromColor(Color(0xff000000 | (b.getUint32(j) >> 8)))
      ];
      colors.sort(
          (a, b) => (b.saturation * b.value).compareTo(a.saturation * a.value));
      color(colors.first.toColor());
      img.dispose();
      codec.dispose();
    } catch (_) {
      note('Could not sample this picture.');
    }
  }

  void color(Color c) => studio.set(part, c.toARGB32() & 0xffffff);
  Widget bar(String label, double value, double lo, double hi,
          ValueChanged<double> cb) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label   ${value.toStringAsFixed(hi > 9 ? 0 : 2)}'),
        Slider(min: lo, max: hi, value: value.clamp(lo, hi), onChanged: cb)
      ]);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: studio,
      builder: (context, _) {
        final h = HSVColor.fromColor(studio.raw(part));
        final hex =
            studio.i(part).toRadixString(16).padLeft(6, '0').toUpperCase();
        final code = jsonEncode(studio.data);
        return Scaffold(
            appBar: AppBar(title: const Text('Theme Studio'), actions: [
              IconButton(
                  onPressed: studio.surprise,
                  tooltip: 'Surprise me',
                  icon: const Icon(Icons.casino_outlined))
            ]),
            body: AuroraBackground(
                child: SafeArea(
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  GlassCard(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(studio.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall),
                                        const SizedBox(height: 12),
                                        Container(
                                            height: 12,
                                            decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                gradient: LinearGradient(
                                                    colors: [
                                                      studio.accent,
                                                      studio.secondary
                                                    ]))),
                                        const SizedBox(height: 10),
                                        const Text(
                                            'Live preview  •  Contrast protected'),
                                        SwitchListTile(
                                            contentPadding: EdgeInsets.zero,
                                            title: const Text('Comfort mode'),
                                            value: ThemeController
                                                .comfortMode.value,
                                            onChanged:
                                                ThemeController.setComfortMode),
                                      ])),
                                  const SizedBox(height: 16),
                                  Wrap(spacing: 6, runSpacing: 4, children: [
                                    for (final p in palettes.entries)
                                      ChoiceChip(
                                          avatar: CircleAvatar(
                                              backgroundColor: Color(
                                                  0xff000000 | p.value[0])),
                                          label: Text(p.key),
                                          selected: studio.name == p.key,
                                          onSelected: (_) => change(p.key))
                                  ]),
                                  const Divider(height: 32),
                                  Wrap(spacing: 6, children: [
                                    for (final k in defaults.keys
                                        .where((k) => !ranges.containsKey(k)))
                                      ChoiceChip(
                                          label: Text(k),
                                          selected: part == k,
                                          onSelected: (_) =>
                                              setState(() => part = k))
                                  ]),
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: CircleAvatar(
                                          backgroundColor: studio.raw(part)),
                                      title: Text('#$hex'),
                                      subtitle: Text(
                                          'RGB   ${studio.i(part) >> 16}   ${(studio.i(part) >> 8) & 255}   ${studio.i(part) & 255}'),
                                      trailing: IconButton(
                                          icon: const Icon(
                                              Icons.photo_library_outlined),
                                          tooltip: 'Sample from photo',
                                          onPressed: pick)),
                                  TextField(
                                      key: ValueKey(part),
                                      decoration: const InputDecoration(
                                          labelText: 'HEX or R,G,B',
                                          hintText: '65F3DC'),
                                      onSubmitted: (s) {
                                        final v =
                                            s.trim().replaceFirst('#', '');
                                        final rgb = v
                                            .split(',')
                                            .map((e) =>
                                                int.tryParse(e.trim()) ?? -1)
                                            .toList();
                                        if (RegExp(r'^[0-9a-fA-F]{6}$')
                                            .hasMatch(v)) {
                                          studio.set(
                                              part, int.parse(v, radix: 16));
                                        } else if (rgb.length == 3 &&
                                            rgb.every(
                                                (e) => e >= 0 && e <= 255)) {
                                          color(Color.fromARGB(
                                              255, rgb[0], rgb[1], rgb[2]));
                                        } else {
                                          note(
                                              'Use six hex digits or three values from 0 to 255.');
                                        }
                                      }),
                                  const SizedBox(height: 16),
                                  Container(
                                      height: 8,
                                      decoration: BoxDecoration(
                                          gradient: LinearGradient(colors: [
                                        for (int j = 0; j <= 12; j++)
                                          HSVColor.fromAHSV(1, j * 30, 1, 1)
                                              .toColor()
                                      ]))),
                                  bar(
                                      'Hue',
                                      h.hue,
                                      0,
                                      360,
                                      (x) =>
                                          color(h.withHue(x % 360).toColor())),
                                  bar(
                                      'Saturation',
                                      h.saturation,
                                      0,
                                      1,
                                      (x) =>
                                          color(h.withSaturation(x).toColor())),
                                  bar('Brightness', h.value, 0, 1,
                                      (x) => color(h.withValue(x).toColor())),
                                  Wrap(children: [
                                    TextButton(
                                        onPressed: () => pick(wallpaper: true),
                                        child: const Text('Local wallpaper')),
                                    if (studio.wallpaper != null)
                                      TextButton(
                                          onPressed: () =>
                                              studio.setWallpaper(null),
                                          child: const Text('Clear wallpaper'))
                                  ]),
                                  for (final k in ranges.keys.take(8))
                                    bar(k, studio.n(k), ranges[k]!.$1,
                                        ranges[k]!.$2, (x) => studio.set(k, x)),
                                  SwitchListTile(
                                      title: const Text('Ambient motion'),
                                      value: studio.motion,
                                      onChanged: (b) =>
                                          studio.set('Motion', b ? 1 : 0)),
                                  SwitchListTile(
                                      title: const Text('Compact navigation'),
                                      value: studio.i('Nav') == 1,
                                      onChanged: (b) =>
                                          studio.set('Nav', b ? 1 : 0)),
                                  for (final group in {
                                    'Scene': [
                                      'Stars',
                                      'Bubbles',
                                      'Rain',
                                      'Petals',
                                      'Ribbons',
                                      'Snow'
                                    ],
                                    'Font': ['System', 'Serif', 'Mono'],
                                    'Transition': transitions
                                  }.entries) ...[
                                    Text(group.key),
                                    Wrap(spacing: 5, children: [
                                      for (final item in group.value.indexed)
                                        ChoiceChip(
                                            label: Text(item.$2),
                                            selected:
                                                studio.i(group.key) == item.$1,
                                            onSelected: (_) =>
                                                studio.set(group.key, item.$1))
                                    ])
                                  ],
                                  const Divider(height: 32),
                                  SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text('Automatic theme'),
                                      subtitle: const Text(
                                          'Switch at 7 am and 7 pm, local time.'),
                                      value: studio.scheduled,
                                      onChanged: (v) => studio.schedule(v)),
                                  if (studio.scheduled)
                                    for (final day in [true, false])
                                      Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(day
                                                ? 'Day palette'
                                                : 'Night palette'),
                                            DropdownButton<String>(
                                                isExpanded: true,
                                                value: day
                                                    ? studio.morning
                                                    : studio.evening,
                                                items: [
                                                  for (final key
                                                      in palettes.keys)
                                                    DropdownMenuItem(
                                                        value: key,
                                                        child: Text(key))
                                                ],
                                                onChanged: (k) =>
                                                    studio.schedule(true,
                                                        day: day ? k : null,
                                                        night: day ? null : k))
                                          ]),
                                  const Divider(height: 32),
                                  TextField(
                                      controller: entry,
                                      maxLength: 32,
                                      decoration: const InputDecoration(
                                          labelText: 'Name this look')),
                                  FilledButton(
                                      onPressed: () {
                                        final k = entry.text.trim();
                                        if (k.isEmpty) return;
                                        studio.saved[k] = {...studio.data};
                                        studio.name = k;
                                        studio.refresh();
                                        entry.clear();
                                      },
                                      child: const Text('Save on device')),
                                  for (final k in studio.saved.keys)
                                    ListTile(
                                        title: Text(k),
                                        onTap: () {
                                          studio.apply(studio.saved[k]);
                                          studio.name = k;
                                          studio.refresh();
                                        },
                                        trailing: IconButton(
                                            tooltip: 'Remove preset',
                                            onPressed: () {
                                              studio.saved.remove(k);
                                              studio.refresh();
                                            },
                                            icon: const Icon(Icons.close))),
                                  Wrap(spacing: 6, children: [
                                    TextButton(
                                        onPressed: () => sync(true),
                                        child: const Text('Upload look')),
                                    TextButton(
                                        onPressed: () => sync(false),
                                        child: const Text('Load from account')),
                                    TextButton(
                                        onPressed: () {
                                          Clipboard.setData(
                                              ClipboardData(text: code));
                                          note('Theme JSON copied.');
                                        },
                                        child: const Text('Copy JSON')),
                                    TextButton(
                                        onPressed: () async => read(
                                            (await Clipboard.getData(
                                                    'text/plain'))
                                                ?.text),
                                        child: const Text('Paste JSON')),
                                    TextButton(
                                        onPressed: () => showDialog(
                                            context: context,
                                            builder: (_) => Dialog(
                                                child: AspectRatio(
                                                    aspectRatio: 1,
                                                    child: QrImageView(
                                                        data: code,
                                                        backgroundColor:
                                                            Colors.white)))),
                                        child: const Text('Show QR')),
                                    TextButton(
                                        onPressed: () async {
                                          bool done = false;
                                          read(await Navigator.push<String>(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (c) => Scaffold(
                                                      appBar: AppBar(
                                                          title: const Text(
                                                              'Scan a theme')),
                                                      body: MobileScanner(
                                                          onDetect: (r) {
                                                        if (!done &&
                                                            r.barcodes
                                                                .isNotEmpty) {
                                                          done = true;
                                                          Navigator.pop(
                                                              c,
                                                              r.barcodes.first
                                                                  .rawValue);
                                                        }
                                                      })))));
                                        },
                                        child: const Text('Scan QR')),
                                    TextButton(
                                        onPressed: () => studio.apply(defaults),
                                        child: const Text('Reset style'))
                                  ])
                                ]))))));
      });
}
