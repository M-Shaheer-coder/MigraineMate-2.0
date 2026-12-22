import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../features/pain_map/pain_location.dart';

typedef Entry = Map<String, dynamic>;
DateTime? dateOf(Entry e) {
  final d = e['date'] ?? e['createdAt'];
  if (d is Timestamp) return d.toDate().toLocal();
  if (d is DateTime) return d.toLocal();
  return DateTime.tryParse('$d')?.toLocal();
}

String day(Entry e) =>
    dateOf(e) == null ? 'Undated' : DateFormat('d MMM y').format(dateOf(e)!);
int score(Entry e) => int.tryParse('${e['severity']}') ?? 0;
String summary(Entry e) => [
      day(e),
      '${score(e)}/10',
      if (e['duration'] != null) e['duration'],
      ...PainLocation.read(e).map((l) => l.label)
    ].join(' · ');
List<String> tags(Entry e, String field) =>
    e[field] is List ? (e[field] as List).whereType<String>().toList() : [];
Map<String, int> frequencies(Iterable<Entry> rows, String field) {
  final counts = <String, int>{};
  for (final e in rows) {
    for (final t in tags(e, field).toSet()) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  return Map.fromEntries(
      counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
}

double minutes(String s) {
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m)\b')
      .allMatches(s.toLowerCase());
  if (m.isEmpty) return -1;
  return m.fold<double>(
      0, (n, v) => n + double.parse(v[1]!) * (v[2]!.startsWith('h') ? 60 : 1));
}

String normalize(String s) {
  var q = s.toLowerCase().trim();
  for (final n in [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten'
  ].indexed) {
    q = q.replaceAll(RegExp('\\b${n.$2}\\b'), '${n.$1}');
  }
  for (final pair in {
    'pichlay mahine': 'last month',
    'kitni': 'how many',
    'اس ماہ': 'this month',
    'پچھلے مہینے': 'last month',
    'کتنے': 'how many',
    'درد': 'pain',
    'مائیگرین': 'migraine'
  }.entries) {
    q = q.replaceAll(pair.key, pair.value);
  }
  return q.replaceAll(RegExp(r'\bis month\b'), 'this month');
}

Entry draft(String text) {
  final q = normalize(text);
  final severity = RegExp(
          r'(?:pain|severity|intensity|migraine)(?: level)?(?: is| of| at)?\s*(10|[1-9])\b|(10|[1-9])\s*(?:/|out of)\s*10')
      .firstMatch(q);
  final duration = RegExp(r'\d+(?:\.\d+)?\s*(?:hours?|hrs?|minutes?|mins?)\b')
      .allMatches(q)
      .map((m) => m[0])
      .join(' ');
  return {
    if (severity != null) 'severity': int.parse(severity[1] ?? severity[2]!),
    'duration': duration,
    'painLocations': [
      for (final a in PainLocation.values)
        if (q.contains(a.label.toLowerCase().replaceFirst('behind ', '')) ||
            q.contains(a.name.toLowerCase()) ||
            a == PainLocation.crown && q.contains('top of my head'))
          a.name
    ],
    'symptoms': [
      for (final s in [
        'Nausea',
        'Dizziness',
        'Fatigue',
        'Aura',
        'Throbbing pain',
        'Sensitivity to light',
        'Sensitivity to sound'
      ])
        if (q.contains(s.toLowerCase()) ||
            s == 'Nausea' && q.contains('nauseous'))
          s
    ],
    'triggers': [
      for (final s in [
        'Stress',
        'Poor sleep',
        'Skipped meal',
        'Dehydration',
        'Certain food',
        'Weather',
        'Screen time'
      ])
        if (q.contains(s.toLowerCase())) s
    ]
  };
}

class Selection {
  final List<Entry> rows;
  final String scope;
  Selection(this.rows, this.scope);
  String get answer {
    if (rows.isEmpty) return 'No matching episodes in $scope.';
    final avg = rows.map(score).reduce((a, b) => a + b) / rows.length;
    String top(String k) => frequencies(rows, k)
        .entries
        .take(3)
        .map((x) => '${x.key} (${x.value})')
        .join(', ');
    final triggers = top('triggers'), symptoms = top('symptoms');
    return [
      '$scope • ${rows.length} episode${rows.length == 1 ? '' : 's'}',
      'Average ${avg.toStringAsFixed(1)}/10 · Peak ${rows.map(score).reduce((a, b) => a > b ? a : b)}/10',
      if (rows.length == 1) summary(rows.first),
      if (triggers.isNotEmpty) 'Recorded triggers — $triggers',
      if (symptoms.isNotEmpty) 'Symptoms — $symptoms'
    ].join('\n');
  }
}

Selection selectEpisodes(List<Entry> all, String text, DateTime now,
    {Selection? previous}) {
  final q = normalize(text);
  bool has(String s) => q.contains(s);
  final follow = previous != null &&
      RegExp(r'\b(them|those|these|their|that|were severe|of them|export|replay)\b')
          .hasMatch(q);
  var rows = [...follow ? previous.rows : all];
  rows.sort(
      (a, b) => (dateOf(b) ?? DateTime(0)).compareTo(dateOf(a) ?? DateTime(0)));
  final filters = [follow ? previous.scope : 'All dates'];
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: now.weekday - 1));
  DateTime? start, end;
  final relative =
      RegExp(r'(?:last|past) (\d+) (days?|months?|weeks?)').firstMatch(q);
  if (relative != null) {
    final n = int.parse(relative[1]!).clamp(1, 3650);
    start = relative[2]!.startsWith('month')
        ? DateTime(now.year, now.month - n, now.day)
        : today.subtract(
            Duration(days: n * (relative[2]!.startsWith('week') ? 7 : 1) - 1));
  } else if (has('last month') || has('previous month')) {
    start = DateTime(now.year, now.month - 1);
    end = DateTime(now.year, now.month);
  } else if (has('this month')) {
    start = DateTime(now.year, now.month);
  } else if (has('last week')) {
    start = monday.subtract(const Duration(days: 7));
    end = monday;
  } else if (has('this week')) {
    start = monday;
  } else if (has('today')) {
    start = today;
  } else if (has('yesterday')) {
    start = today.subtract(const Duration(days: 1));
    end = today;
  }
  if (start != null) {
    final from = start, until = end ?? today.add(const Duration(days: 1));
    rows.removeWhere((e) {
      final d = dateOf(e);
      return d == null || d.isBefore(from) || !d.isBefore(until);
    });
    filters[0] =
        '${DateFormat.yMMMd().format(from)} – ${DateFormat.yMMMd().format(until.subtract(const Duration(days: 1)))}';
  }
  final exact =
      RegExp(r'(?:severity|pain(?: level)?) (?:of |is |at )?(10|[1-9])\b')
          .firstMatch(q);
  if (exact != null) {
    rows.removeWhere((e) => score(e) != int.parse(exact[1]!));
    filters.add('pain ${exact[1]}/10');
  }
  final over = RegExp(
          r'(above|over|at least|below|under|greater than|more than) (\d+)(?!\d|\s*(?:hour|hr|min|day|week|month))')
      .firstMatch(q);
  if (has('not severe')) {
    rows.removeWhere((e) => score(e) >= 8);
    filters.add('under 8');
  }
  if (has('severe') && !has('not severe')) {
    rows.removeWhere((e) => score(e) < 8);
    filters.add('8–10');
  }
  if (over != null) {
    final n = int.parse(over[2]!);
    rows.removeWhere((e) => switch (over[1]) {
          'below' || 'under' => score(e) >= n,
          'at least' => score(e) < n,
          _ => score(e) <= n
        });
    filters.add('pain ${over[0]}');
  }
  final dur = RegExp(
          r'(?:over|more than|longer than|above) (\d+\s*(?:hours?|hrs?|minutes?|mins?))')
      .firstMatch(q);
  if (dur != null) {
    rows.removeWhere((e) => minutes('${e['duration']}') <= minutes(dur[1]!));
    filters.add('longer than ${dur[1]}');
  }
  for (final k in ['triggers', 'symptoms', 'painLocations']) {
    for (final v in tags(draft(q), k)) {
      rows.removeWhere((e) => !tags(e, k).contains(v));
      filters.add(v);
    }
  }
  if (has('worst') || has('highest')) {
    rows.sort((a, b) => score(b).compareTo(score(a)));
    rows = rows.take(1).toList();
    filters.add('highest');
  }
  final last = RegExp(r'last (\d+) (?:episodes|migraines)').firstMatch(q);
  if (last != null) {
    rows = rows.take(int.parse(last[1]!)).toList();
    filters.add(last[0]!);
  } else if (RegExp(r'\b(latest|last episode\b|last migraine\b)').hasMatch(q)) {
    rows = rows.take(1).toList();
    filters.add('latest');
  }
  return Selection(rows, filters.join(' · '));
}
