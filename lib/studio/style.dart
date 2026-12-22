import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const palettes = <String, List<int>>{
  'Neural Galaxy': [0x65f3dc, 0xb89bff, 0x090c21],
  'Liquid Ocean': [0x67e1ff, 0x54fbb6, 0x031d30],
  'Solar Flare': [0xffbe64, 0xff7868, 0x230f0b],
  'Cyber Matrix': [0x73ff94, 0xa5ffda, 0x02150c],
  'Sakura': [0xffadd6, 0xffc792, 0x261122],
  'Arctic Frost': [0xd4faff, 0x87baff, 0x0a1b2b],
  'AMOLED Black': [0xffffff, 0xa8afff, 0],
  'Prism': [0xff91ed, 0x63eafa, 0x160929],
  'Interstellar': [0x9ba9ff, 0xff8fcb, 0x09051f],
  'Nature': [0xb5ea75, 0x80efcf, 0x0c1a10],
  'Liquid Glass': [0xc9d7ff, 0x81ccff, 0x101b30],
  'Oceanic Noir': [0xd4d9ec, 0xabb8ce, 0x182b37],
  'Night violet': [0xcbabff, 0x64f4ff, 0x190e2d],
};
const transitions = [
  'Morph',
  'Ripple',
  'Sweep',
  'Portal',
  'Instant',
  'Stardust',
  'Liquid',
  'Prism burst'
];
const defaults = <String, num>{
  'Accent': 0x65f3dc,
  'Secondary': 0xb89bff,
  'Background': 0x090c21,
  'Text': 0xffffff,
  'Orb': 0x65f3dc,
  'Brain': 0x65f3dc,
  'Radius': 24,
  'Opacity': .89,
  'Blur': 8,
  'Glow': .10,
  'Particles': 32,
  'Speed': 1.0,
  'Angle': 45,
  'Type size': 1.0,
  'Transition': 0,
  'Font': 0,
  'Motion': 1,
  'Scene': 0,
  'Nav': 0
};

class Studio extends ChangeNotifier {
  Map<String, num> data = {...defaults};
  Map<String, dynamic> saved = {};
  Uint8List? wallpaper;
  Future<void> setWallpaper(Uint8List? value) async {
    wallpaper = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    if (value == null) {
      await p.remove('wall');
    } else {
      await p.setString('wall', base64Encode(value));
    }
  }

  bool scheduled = false;
  String morning = 'Liquid Ocean', evening = 'Night violet';
  bool? lastDay;
  void checkClock(DateTime now) {
    if (!scheduled) return;
    final daytime = now.hour >= 7 && now.hour < 19;
    if (lastDay == daytime) return;
    lastDay = daytime;
    preset(daytime ? morning : evening);
  }

  void schedule(bool enabled, {String? day, String? night}) {
    scheduled = enabled;
    morning = day ?? morning;
    evening = night ?? evening;
    lastDay = null;
    if (enabled) {
      checkClock(DateTime.now());
    } else {
      refresh();
    }
  }

  String name = 'Neural Galaxy';
  double n(String key) => data[key]!.toDouble();
  int i(String key) => data[key]!.toInt();
  Color raw(String key) => Color(0xff000000 | i(key));
  Color get background => Color.lerp(raw('Background'), Colors.black,
      raw('Background').computeLuminance() > .035 ? .85 : 0)!;
  Color safe(String key) {
    var c = raw(key);
    while (c.computeLuminance() < (key == 'Text' ? .78 : .52)) {
      c = Color.lerp(c, Colors.white, .1)!;
    }
    return c;
  }

  Color get accent => safe('Accent');
  Color get secondary => safe('Secondary');
  Color get surface => Color.lerp(background, secondary, .095)!;
  bool get motion => i('Motion') != 0;
  bool animate(BuildContext c) =>
      motion &&
      !MediaQuery.disableAnimationsOf(c) &&
      Theme.of(c).brightness == Brightness.dark;
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    if (p.containsKey('wall')) wallpaper = base64Decode(p.getString('wall')!);
    scheduled = p.getBool('scheduled') ?? false;
    if (palettes.containsKey(p.getString('dayTheme')))
      morning = p.getString('dayTheme')!;
    if (palettes.containsKey(p.getString('nightTheme')))
      evening = p.getString('nightTheme')!;
    saved = jsonDecode(p.getString('looks') ?? '{}');
    final old = p.getString('currentLook');
    if (old != null) {
      apply(jsonDecode(old), persist: false);
      name = p.getString('paletteName') ?? 'Custom';
    }
    checkClock(DateTime.now());
    notifyListeners();
  }

  void refresh() {
    notifyListeners();
    SharedPreferences.getInstance().then((p) {
      p.setString('currentLook', jsonEncode(data));
      p.setString('paletteName', name);
      p.setBool('scheduled', scheduled);
      p.setString('dayTheme', morning);
      p.setString('nightTheme', evening);
      p.setString('looks', jsonEncode(saved));
    });
  }

  void set(String key, num value) {
    data[key] = value;
    name = 'Custom';
    refresh();
  }

  void preset(String key) {
    final p = palettes[key]!;
    name = key;
    data.addAll({
      'Scene': switch (key) {
        'Liquid Ocean' || 'Liquid Glass' => 1,
        'Cyber Matrix' => 2,
        'Nature' || 'Sakura' => 3,
        'Solar Flare' || 'Prism' => 4,
        'Arctic Frost' => 5,
        _ => 0
      },
      'Accent': p[0],
      'Secondary': p[1],
      'Background': p[2],
      'Orb': p[1],
      'Brain': p[0],
      'Text': 0xffffff
    });
    refresh();
  }

  void apply(dynamic obj, {bool persist = true}) {
    if (obj is! Map || obj['Accent'] is! num) throw const FormatException();
    final next = {...defaults};
    for (final k in defaults.keys) {
      final v = obj[k];
      if (v is! num || !v.isFinite) continue;
      final bounds = ranges[k] ?? (0.0, 16777215.0);
      next[k] = v.clamp(bounds.$1, bounds.$2);
    }
    data = next;
    name = 'Custom';
    if (persist) refresh();
  }

  void surprise() {
    final r = Random();
    preset(palettes.keys.elementAt(r.nextInt(palettes.length)));
    set('Accent', r.nextInt(0xffffff));
  }
}

const ranges = <String, (double, double)>{
  'Radius': (0, 36),
  'Opacity': (.65, 1),
  'Blur': (0, 20),
  'Glow': (0, .3),
  'Particles': (0, 80),
  'Speed': (.4, 2),
  'Angle': (0, 360),
  'Type size': (.95, 1.3),
  'Transition': (0, 7),
  'Font': (0, 2),
  'Motion': (0, 1),
  'Scene': (0, 5),
  'Nav': (0, 1)
};
final studio = Studio();
