import '../screens/diary/add_episode_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../features/pain_map/pain_map.dart';

import 'glass_card.dart';

class MigraineCalendar extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> episodes;

  const MigraineCalendar({
    super.key,
    required this.episodes,
  });

  @override
  State<MigraineCalendar> createState() => _MigraineCalendarState();
}

class _MigraineCalendarState extends State<MigraineCalendar> {
  DateTime _month = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  DateTime? _episodeDate(Map<String, dynamic> data) {
    final value = data['date'] ?? data['createdAt'];

    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;

    return null;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _episodesFor(
    DateTime date,
  ) {
    return widget.episodes.where((episode) {
      final episodeDate = _episodeDate(episode.data());

      return episodeDate != null &&
          episodeDate.year == date.year &&
          episodeDate.month == date.month &&
          episodeDate.day == date.day;
    }).toList();
  }

  void _changeMonth(int amount) {
    setState(() {
      _month = DateTime(_month.year, _month.month + amount, 1);
    });
  }

  Color _severityColor(int severity, bool lightMode) {
    if (lightMode) {
      if (severity <= 3) return const Color(0xFF39745B);
      if (severity <= 6) return const Color(0xFF94620B);
      return const Color(0xFFA64B58);
    }

    if (severity <= 3) return const Color(0xFF39D9A8);
    if (severity <= 6) return const Color(0xFFFFC857);
    return const Color(0xFFFF70B7);
  }

  bool _sameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lightMode = theme.brightness == Brightness.light;

    final textColor = colors.onSurface;
    final mutedColor =
        lightMode ? const Color(0xFF6F5B4D) : const Color(0xFFA9ABB2);

    final firstDay = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final startingWeekday = firstDay.weekday - 1;

    final monthEpisodes = widget.episodes.where((episode) {
      final date = _episodeDate(episode.data());

      return date != null &&
          date.year == _month.year &&
          date.month == _month.month;
    }).length;

    final selectedEpisodes = _episodesFor(_selectedDate);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month,
                color: colors.primary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Migraine Calendar',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: Icon(
                  Icons.chevron_left,
                  color: textColor,
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: Icon(
                  Icons.chevron_right,
                  color: textColor,
                ),
              ),
            ],
          ),
          Text(
            '${_monthName(_month.month)} ${_month.year}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.bolt,
                size: 17,
                color: colors.secondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                  child: Text(
                '$monthEpisodes migraine ${monthEpisodes == 1 ? 'episode' : 'episodes'} this month',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              )),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        MediaQuery.sizeOf(context).width < 400 ||
                                MediaQuery.textScalerOf(context).scale(1) > 1.1
                            ? day[0]
                            : day,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: startingWeekday + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 7,
              crossAxisSpacing: 5,
              mainAxisExtent: 55,
            ),
            itemBuilder: (context, index) {
              if (index < startingWeekday) {
                return const SizedBox();
              }

              final day = index - startingWeekday + 1;
              final date = DateTime(_month.year, _month.month, day);
              final dayEpisodes = _episodesFor(date);
              final hasEpisode = dayEpisodes.isNotEmpty;

              final isSelected = _sameDate(date, _selectedDate);
              final isToday = _sameDate(date, DateTime.now());

              final severity = hasEpisode
                  ? (dayEpisodes.first.data()['severity'] as num?)?.toInt() ?? 0
                  : 0;

              final severityColor = _severityColor(severity, lightMode);

              final cellBackground = isSelected
                  ? colors.primary.withValues(alpha: 0.18)
                  : hasEpisode
                      ? severityColor.withValues(alpha: 0.12)
                      : (lightMode
                          ? const Color(0xFFF5EDE3)
                          : Colors.white.withValues(alpha: 0.035));

              final borderColor = isSelected
                  ? colors.primary
                  : isToday
                      ? colors.secondary
                      : hasEpisode
                          ? severityColor.withValues(alpha: 0.65)
                          : colors.outline.withValues(alpha: 0.45);

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onLongPress: date.isAfter(DateTime.now())
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => AddEpisodeScreen(
                                  initialData: {'date': date}))),
                  onTap: () {
                    setState(() {
                      _selectedDate = date;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: cellBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: borderColor,
                        width: isSelected || isToday ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$day',
                          textScaler: TextScaler.linear(
                              MediaQuery.textScalerOf(context)
                                  .scale(1)
                                  .clamp(1.0, 1.25)),
                          style: TextStyle(
                            fontWeight: isSelected || hasEpisode
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: textColor,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (hasEpisode)
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: severityColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Divider(color: colors.outline.withValues(alpha: 0.55)),
          Text(
            'Entries on ${_selectedDate.day} ${_monthName(_selectedDate.month)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: textColor,
            ),
          ),
          const SizedBox(height: 9),
          if (selectedEpisodes.isEmpty)
            Text(
              'No migraine episodes recorded on this date.',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            )
          else
            ...selectedEpisodes.map((episode) {
              final data = episode.data();

              final severity = (data['severity'] as num?)?.toInt() ?? 0;

              final symptoms = data['symptoms'] is List
                  ? (data['symptoms'] as List).join(', ')
                  : 'Not recorded';

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: lightMode
                        ? const Color(0xFFF3E9DC)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.outline.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Severity: $severity/10',
                        style: TextStyle(
                          color: _severityColor(severity, lightMode),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Duration: ${data['duration'] ?? 'Not recorded'}',
                        style: TextStyle(color: textColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Symptoms: $symptoms',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                        ),
                      ),
                      EpisodeMapLink(data),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month - 1];
  }
}
