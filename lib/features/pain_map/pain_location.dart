// These are places where a person felt pain. They are not brain diagnoses.
// The model faces us, so its positive X is the person's own left.
enum PainLocation {
  forehead('Forehead', 0, .54, .56, 0),
  leftTemple('Left temple', .355, .37, .26, 1.1),
  rightTemple('Right temple', -.355, .37, .26, -1.1),
  leftEye('Behind left eye', .164, .252, .5, .28),
  rightEye('Behind right eye', -.164, .252, .5, -.28),
  crown('Top of head', 0, .93, .05, 0),
  back('Back of head', 0, .29, -.46, 3.14159),
  neck('Neck', 0, -.175, -.404, 3.14159),
  wholeHead('Whole head', 0, .45, 0, .65);

  const PainLocation(this.label, this.x, this.y, this.z, this.angle);

  final String label;
  final double x, y, z, angle;

  // Firestore stores stable enum names, so changing a label is safe.
  static Set<PainLocation> read(Map<String, dynamic>? episode) {
    final raw = episode?['painLocations'];
    if (raw is! List) return {};
    final byName = {for (final area in values) area.name: area};
    return {
      for (final key in raw)
        if (byName[key] case final PainLocation area) area,
    };
  }

  // Whole head replaces the individual head areas. Neck is independent.
  static Set<PainLocation> toggle(
      Set<PainLocation> current, PainLocation area) {
    final next = {...current};
    if (next.remove(area)) return next;
    if (area == wholeHead) {
      next.removeWhere((value) => value != neck);
    } else if (area != neck) {
      next.remove(wholeHead);
    }
    return next..add(area);
  }
}

// Count an area once per entry, even if an older record contains duplicates.
// An entry without locations must not look like a pain-free day.
class PainHistory {
  PainHistory(Iterable<Map<String, dynamic>> episodes) {
    for (final episode in episodes) {
      final locations = PainLocation.read(episode);
      if (locations.isEmpty) continue;
      mapped++;
      for (final location in locations) {
        counts[location] = (counts[location] ?? 0) + 1;
      }
    }
  }
  int mapped = 0;
  final counts = <PainLocation, int>{};

  List<PainLocation> get ranked => counts.keys.toList()
    ..sort((a, b) {
      final order = counts[b]!.compareTo(counts[a]!);
      return order == 0 ? a.index.compareTo(b.index) : order;
    });
}
