import '../../studio/style.dart';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../features/pain_map/pain_map.dart';

import '../../services/data_service.dart';

class InsightsScreen extends StatelessWidget {
  final List<Map<String, dynamic>>? sample;
  const InsightsScreen({super.key, this.sample});

  // Chart and text colors
  static const Color cyan = Color(0xFF63C9C0);
  static const Color violet = Color(0xFFB9A2E8);
  static const Color pink = Color(0xFFE0B878);
  static const Color blue = Color(0xFF91A9C5);
  static const Color muted = Color(0xFFC9BEDA);

  // Purple background and frames
  static const Color navy = Color(0xFF211B35);
  static const Color cardNavy = Color(0xFF302747);
  static const Color borderColor = Color(0xFF514268);
  static const Color backgroundPurple = Color(0xFF1B162B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: studio.background,
      appBar: AppBar(title: const Text("Insights")),
      body: sample != null
          ? _buildDashboard(sample!)
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: DataService().watch('episodes'),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load your insights.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: cyan),
                  );
                }

                final episodes =
                    snapshot.data!.docs.map((doc) => doc.data()).toList();

                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        studio.surface,
                        studio.background,
                        studio.surface,
                      ],
                    ),
                  ),
                  child: _buildDashboard(episodes),
                );
              },
            ),
    );
  }

  Widget _buildDashboard(List<Map<String, dynamic>> episodes) {
    final datedEpisodes = episodes
        .map((episode) => _EpisodeData(episode, _episodeDate(episode)))
        .where((episode) => episode.date != null)
        .toList()
      ..sort((a, b) => a.date!.compareTo(b.date!));

    final severities = episodes
        .map((episode) => episode['severity'])
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList();

    final total = episodes.length;

    final average = severities.isEmpty
        ? 0.0
        : severities.reduce((a, b) => a + b) / severities.length;

    final highest =
        severities.isEmpty ? 0.0 : severities.reduce((a, b) => a > b ? a : b);

    final weekly = _weeklyCounts(datedEpisodes);
    final monthly = _monthlyCounts(datedEpisodes);
    final symptoms = _countItems(episodes, 'symptoms');
    final triggers = _countItems(episodes, 'triggers');

    final recent = datedEpisodes.length > 10
        ? datedEpisodes.sublist(datedEpisodes.length - 10)
        : datedEpisodes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 115),
      children: [
        _buildHeader(total),
        const SizedBox(height: 24),
        PainHistoryCard(episodes),
        const SizedBox(height: 12),
        _buildMetricGrid(total, average, highest),
        const SizedBox(height: 26),
        _sectionTitle(
          'Severity Analytics',
          'Your migraine intensity over time',
        ),
        const SizedBox(height: 13),
        _buildSeverityChart(recent),
        const SizedBox(height: 24),
        _sectionTitle(
          'Weekly Activity',
          'Migraine episodes across the last 7 days',
        ),
        const SizedBox(height: 13),
        _buildWeeklyChart(weekly),
        const SizedBox(height: 24),
        _sectionTitle(
          'Monthly Overview',
          'Your activity over the last 6 months',
        ),
        const SizedBox(height: 13),
        _buildMonthlyChart(monthly),
        const SizedBox(height: 24),
        _sectionTitle(
          'Symptom Breakdown',
          'What you commonly experience',
        ),
        const SizedBox(height: 13),
        _buildSymptomChart(symptoms),
        const SizedBox(height: 24),
        _sectionTitle(
          'Common Triggers',
          'Patterns recorded in your diary',
        ),
        const SizedBox(height: 13),
        _buildRankingCard(triggers, 'No triggers recorded yet.'),
        const SizedBox(height: 24),
        _buildInsightNote(),
      ],
    );
  }

  Widget _buildHeader(int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'INSIGHTS & ANALYTICS',
          style: TextStyle(
            color: cyan,
            fontSize: 11,
            letterSpacing: 3,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'Your Health,\nDecoded.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 32,
            height: 1.15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '$total recorded migraine episodes • Live Firestore data',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildMetricGrid(
    int total,
    double average,
    double highest,
  ) {
    return Column(
      children: [
        const SizedBox(height: 8),
        _MetricCard(
          title: 'TOTAL EPISODES',
          value: '$total',
          subtitle: 'All recorded entries',
          icon: Icons.bolt_rounded,
        ),
        const SizedBox(height: 8),
        _MetricCard(
          title: 'AVERAGE SEVERITY',
          value: average.toStringAsFixed(1),
          subtitle: 'Out of 10',
          icon: Icons.insights_rounded,
        ),
        const SizedBox(height: 8),
        _MetricCard(
          title: 'HIGHEST SEVERITY',
          value: highest.toStringAsFixed(0),
          subtitle: 'Maximum recorded',
          icon: Icons.trending_up_rounded,
        ),
        const SizedBox(height: 8),
        _MetricCard(
          title: 'TRACKING STATUS',
          value: total == 0 ? 'Start' : 'Active',
          subtitle: 'Keep logging consistently',
          icon: Icons.auto_graph_rounded,
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildSeverityChart(List<_EpisodeData> episodes) {
    final valid =
        episodes.where((episode) => episode.data['severity'] is num).toList();

    if (valid.isEmpty) {
      return _emptyCard(
        'Record migraine episodes to see your severity trend.',
      );
    }

    final spots = valid.asMap().entries.map((entry) {
      return FlSpot(
        entry.key.toDouble(),
        (entry.value.data['severity'] as num).toDouble(),
      );
    }).toList();

    return _FrameCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartHeading(
            title: 'SEVERITY TREND',
            icon: Icons.show_chart,
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 205,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 10,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.08),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 2,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          color: muted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    barWidth: 3,
                    color: cyan,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          cyan.withValues(alpha: 0.20),
                          cyan.withValues(alpha: 0.01),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 700),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Severity scale: 0–10',
            style: TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(List<int> counts) {
    final maxCount = counts.fold<int>(
      0,
      (previous, value) => previous > value ? previous : value,
    );

    const days = ['6d', '5d', '4d', '3d', '2d', '1d', 'Today'];

    return _FrameCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartHeading(
            title: 'EPISODES PER DAY',
            icon: Icons.bar_chart,
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: math.max(4, maxCount + 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();

                        if (index < 0 || index >= days.length) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            days[index],
                            style: const TextStyle(
                              color: muted,
                              fontSize: 12,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (index) {
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: counts[index].toDouble(),
                        width: 17,
                        borderRadius: BorderRadius.circular(7),
                        color: violet,
                      ),
                    ],
                  );
                }),
              ),
              duration: const Duration(milliseconds: 700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(List<int> counts) {
    final maxCount = counts.fold<int>(
      0,
      (previous, value) => previous > value ? previous : value,
    );

    final labels = List.generate(6, (index) {
      final date = DateTime(
        DateTime.now().year,
        DateTime.now().month - 5 + index,
      );
      return _monthName(date.month);
    });

    return _FrameCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartHeading(
            title: 'MONTHLY EPISODE COUNT',
            icon: Icons.calendar_month,
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: math.max(4, maxCount + 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();

                        if (index < 0 || index >= labels.length) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            labels[index],
                            style: const TextStyle(
                              color: muted,
                              fontSize: 12,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(6, (index) {
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: counts[index].toDouble(),
                        width: 22,
                        borderRadius: BorderRadius.circular(7),
                        color: blue,
                      ),
                    ],
                  );
                }),
              ),
              duration: const Duration(milliseconds: 700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomChart(Map<String, int> symptoms) {
    final entries = symptoms.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    const colors = [
      cyan,
      violet,
      blue,
      pink,
      Color(0xFF8FB8A8),
      Color(0xFFB8C5D4),
    ];

    if (entries.isEmpty) {
      return _emptyCard('Your recorded symptoms will appear here.');
    }

    final visible = entries.take(6).toList();

    final total = visible.fold<int>(
      0,
      (accumulator, item) => accumulator + item.value,
    );

    return _FrameCard(
      child: Column(
        children: [
          const _ChartHeading(
            title: 'SYMPTOM DISTRIBUTION',
            icon: Icons.pie_chart_outline,
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 205,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 48,
                sectionsSpace: 4,
                sections: visible.asMap().entries.map((entry) {
                  final item = entry.value;

                  return PieChartSectionData(
                    value: item.value.toDouble(),
                    color: colors[entry.key % colors.length],
                    radius: 27,
                    title: total == 0
                        ? ''
                        : '${(item.value / total * 100).round()}%',
                    titleStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                }).toList(),
              ),
              duration: const Duration(milliseconds: 700),
            ),
          ),
          const SizedBox(height: 14),
          ...visible.asMap().entries.map((entry) {
            return _LegendRow(
              color: colors[entry.key % colors.length],
              label: entry.value.key,
              count: entry.value.value,
            );
          }),
          if (entries.length > 6)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Showing the 6 most frequently recorded symptoms.',
                style: TextStyle(color: muted, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRankingCard(
    Map<String, int> values,
    String emptyMessage,
  ) {
    final entries = values.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) return _emptyCard(emptyMessage);

    final top = entries.take(5).toList();
    final maxValue = top.first.value;

    return _FrameCard(
      child: Column(
        children: top.map((entry) {
          final progress = maxValue == 0 ? 0.0 : entry.value / maxValue;

          return Padding(
            padding: const EdgeInsets.only(bottom: 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value} times',
                      style: const TextStyle(
                        color: cyan,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: violet.withValues(alpha: 0.12),
                    valueColor: const AlwaysStoppedAnimation<Color>(cyan),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInsightNote() {
    return _FrameCard(
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: cyan,
            size: 26,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A LITTLE REMINDER',
                  style: TextStyle(
                    color: cyan,
                    fontSize: 10,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Consistent tracking can help you notice patterns in '
                  'your symptoms and possible triggers. These charts '
                  'summarize your recorded data; they do not diagnose '
                  'medical conditions.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.6,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message) {
    return _FrameCard(
      child: SizedBox(
        height: 95,
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
      ),
    );
  }

  Map<String, int> _countItems(
    List<Map<String, dynamic>> episodes,
    String field,
  ) {
    final result = <String, int>{};

    for (final episode in episodes) {
      final items = episode[field];

      if (items is Iterable) {
        for (final item in items) {
          final name = item.toString().trim();

          if (name.isNotEmpty) {
            result[name] = (result[name] ?? 0) + 1;
          }
        }
      }
    }

    return result;
  }

  List<int> _weeklyCounts(List<_EpisodeData> episodes) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));

      return episodes.where((episode) {
        final date = episode.date!;

        return date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).length;
    });
  }

  List<int> _monthlyCounts(List<_EpisodeData> episodes) {
    final now = DateTime.now();

    return List.generate(6, (index) {
      final month = DateTime(now.year, now.month - 5 + index);

      return episodes.where((episode) {
        final date = episode.date!;

        return date.year == month.year && date.month == month.month;
      }).length;
    });
  }

  DateTime? _episodeDate(Map<String, dynamic> data) {
    final value = data['date'] ?? data['createdAt'];

    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);

    return null;
  }

  String _monthName(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return names[month - 1];
  }
}

class _EpisodeData {
  final Map<String, dynamic> data;
  final DateTime? date;

  const _EpisodeData(this.data, this.date);
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return _FrameCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.circle,
                color: InsightsScreen.cyan,
                size: 9,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: InsightsScreen.muted,
                    fontSize: 12,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFA7FCF0),
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          Row(
            children: [
              Icon(
                icon,
                color: InsightsScreen.cyan,
                size: 13,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  subtitle,
                  style: const TextStyle(
                    color: InsightsScreen.muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartHeading extends StatelessWidget {
  final String title;
  final IconData icon;

  const _ChartHeading({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: Text(
          title,
          style: const TextStyle(
            color: InsightsScreen.muted,
            fontSize: 10,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
          ),
        )),
        const SizedBox(width: 6),
        Icon(
          icon,
          color: InsightsScreen.cyan,
          size: 19,
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final int count;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
              ),
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// Shared purple frames with hover animation
class _FrameCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _FrameCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  State<_FrameCard> createState() => _FrameCardState();
}

class _FrameCardState extends State<_FrameCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.015 : 1,
        duration: const Duration(milliseconds: 180),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: studio.surface,
            borderRadius: BorderRadius.circular(studio.n('Radius')),
            border: Border.all(
              color: _hovered
                  ? const Color(0xFF9B82C1)
                  : InsightsScreen.borderColor,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9B82C1).withValues(
                  alpha: _hovered ? 0.15 : 0.04,
                ),
                blurRadius: _hovered ? 18 : 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
