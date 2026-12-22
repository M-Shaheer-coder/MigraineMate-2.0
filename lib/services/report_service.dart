import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReportService {
  static const PdfColor navy = PdfColor(0.08, 0.13, 0.25);
  static const PdfColor cyan = PdfColor(0.10, 0.72, 0.80);
  static const PdfColor violet = PdfColor(0.43, 0.34, 0.78);
  static const PdfColor light = PdfColor(0.95, 0.97, 0.99);
  static const PdfColor muted = PdfColor(0.40, 0.45, 0.53);
  static const PdfColor border = PdfColor(0.87, 0.90, 0.94);
  static const PdfColor white = PdfColors.white;

  Future<void> createEpisodeReport(
    List<Map<String, dynamic>> episodes,
  ) async {
    final sortedEpisodes = List<Map<String, dynamic>>.from(episodes);

    sortedEpisodes.sort((a, b) {
      final dateA = _episodeDate(a) ?? DateTime(2000);
      final dateB = _episodeDate(b) ?? DateTime(2000);
      return dateB.compareTo(dateA);
    });

    final total = sortedEpisodes.length;

    final severities =
        sortedEpisodes.map((episode) => _severity(episode)).toList();

    final averageSeverity =
        severities.isEmpty ? 0.0 : severities.reduce((a, b) => a + b) / total;

    final highestSeverity =
        severities.isEmpty ? 0 : severities.reduce((a, b) => a > b ? a : b);

    final symptoms = _countValues(sortedEpisodes, 'symptoms');
    final triggers = _countValues(sortedEpisodes, 'triggers');

    final monthlyCounts = _monthlyCounts(sortedEpisodes);
    final severityGroups = _severityGroups(sortedEpisodes);

    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 42),
        header: (context) => _pageHeader(context),
        footer: (context) => _pageFooter(context),
        build: (context) {
          return [
            _heroSection(),
            pw.SizedBox(height: 20),
            _sectionTitle('Health Overview', 'YOUR TRACKING SUMMARY'),
            pw.SizedBox(height: 10),
            pw.Row(
              children: [
                pw.Expanded(
                  child: _statCard(
                    'TOTAL EPISODES',
                    '$total',
                    'Recorded migraine episodes',
                    cyan,
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: _statCard(
                    'AVERAGE SEVERITY',
                    '${averageSeverity.toStringAsFixed(1)}/10',
                    'Across all recorded episodes',
                    violet,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Row(
              children: [
                pw.Expanded(
                  child: _statCard(
                    'HIGHEST SEVERITY',
                    '$highestSeverity/10',
                    'Highest recorded pain level',
                    PdfColors.orange,
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: _statCard(
                    'TRACKING PERIOD',
                    _trackingPeriod(sortedEpisodes),
                    'From first to latest record',
                    PdfColors.blue,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 22),
            _sectionTitle('Monthly Activity', 'RECENT SIX MONTHS'),
            pw.SizedBox(height: 10),
            _monthlyChart(monthlyCounts),
            pw.SizedBox(height: 22),
            _sectionTitle('Severity Distribution', 'PAIN LEVELS'),
            pw.SizedBox(height: 10),
            _severityChart(severityGroups),
            pw.SizedBox(height: 22),
            _sectionTitle('Common Symptoms', 'MOST FREQUENTLY RECORDED'),
            pw.SizedBox(height: 10),
            _rankingList(symptoms, 'No symptoms have been recorded yet.'),
            pw.SizedBox(height: 22),
            _sectionTitle('Common Triggers', 'POSSIBLE PATTERNS'),
            pw.SizedBox(height: 10),
            _rankingList(triggers, 'No triggers have been recorded yet.'),
            pw.NewPage(),
            _sectionTitle('Migraine Episode History', 'DETAILED RECORDS'),
            pw.SizedBox(height: 6),
            pw.Text(
              '$total episode records included in this report.',
              style: pw.TextStyle(
                fontSize: 9,
                color: muted,
              ),
            ),
            pw.SizedBox(height: 14),
            if (sortedEpisodes.isEmpty)
              _emptyState('No migraine episodes were found.')
            else
              ...sortedEpisodes.asMap().entries.map((entry) {
                return _episodeCard(
                  entry.value,
                  entry.key + 1,
                );
              }),
            pw.SizedBox(height: 20),
            _disclaimer(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => document.save(),
      name: 'MigraineMate_Health_Report.pdf',
    );
  }

  pw.Widget _pageHeader(pw.Context context) {
    if (context.pageNumber == 1) {
      return pw.SizedBox();
    }

    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 9),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: border),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'MIGRAINEMATE',
            style: pw.TextStyle(
              color: navy,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          pw.Text(
            'HEALTH ANALYTICS REPORT',
            style: pw.TextStyle(
              color: muted,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pageFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 9),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: border),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Personal wellness tracking report',
            style: pw.TextStyle(
              color: muted,
              fontSize: 8,
            ),
          ),
          pw.Text(
            'Page ${context.pageNumber}',
            style: pw.TextStyle(
              color: navy,
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _heroSection() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(22),
      decoration: pw.BoxDecoration(
        color: navy,
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'MIGRAINEMATE',
            style: pw.TextStyle(
              color: cyan,
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Health Analytics Report',
            style: pw.TextStyle(
              color: white,
              fontSize: 25,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 7),
          pw.Text(
            'Your migraine tracking history, patterns and personal insights.',
            style: const pw.TextStyle(
              color: PdfColor(0.82, 0.86, 0.94),
              fontSize: 10,
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: pw.BoxDecoration(
              color: PdfColor(0.15, 0.22, 0.37),
              borderRadius: pw.BorderRadius.circular(7),
            ),
            child: pw.Text(
              'GENERATED ${DateFormat('dd MMM yyyy').format(DateTime.now()).toUpperCase()}',
              style: pw.TextStyle(
                color: white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title, String subtitle) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          subtitle,
          style: pw.TextStyle(
            color: cyan,
            fontSize: 7,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          title,
          style: pw.TextStyle(
            color: navy,
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _statCard(
    String label,
    String value,
    String description,
    PdfColor accent,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 25,
            height: 3,
            color: accent,
          ),
          pw.SizedBox(height: 9),
          pw.Text(
            label,
            style: pw.TextStyle(
              color: muted,
              fontSize: 7,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: navy,
              fontSize: 21,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            description,
            style: const pw.TextStyle(
              color: muted,
              fontSize: 7,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _monthlyChart(Map<String, int> values) {
    final maxValue = values.values.fold<int>(
      1,
      (previous, value) => previous > value ? previous : value,
    );

    return pw.Container(
      padding: const pw.EdgeInsets.all(13),
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        children: values.entries.map((entry) {
          return _barRow(
            entry.key,
            entry.value,
            maxValue,
            cyan,
          );
        }).toList(),
      ),
    );
  }

  pw.Widget _severityChart(Map<String, int> values) {
    final maxValue = values.values.fold<int>(
      1,
      (previous, value) => previous > value ? previous : value,
    );

    return pw.Container(
      padding: const pw.EdgeInsets.all(13),
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        children: values.entries.map((entry) {
          return _barRow(
            entry.key,
            entry.value,
            maxValue,
            violet,
          );
        }).toList(),
      ),
    );
  }

  pw.Widget _barRow(
    String label,
    int value,
    int maxValue,
    PdfColor color,
  ) {
    final width = maxValue == 0 ? 0.0 : 190.0 * value / maxValue;

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 85,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                color: navy,
                fontSize: 8,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Container(
              height: 9,
              decoration: pw.BoxDecoration(
                color: border,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Container(
                  width: width,
                  height: 9,
                  decoration: pw.BoxDecoration(
                    color: color,
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
          ),
          pw.SizedBox(width: 8),
          pw.SizedBox(
            width: 18,
            child: pw.Text(
              '$value',
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                color: navy,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _rankingList(
    Map<String, int> values,
    String emptyMessage,
  ) {
    final sorted = values.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sorted.isEmpty) {
      return _emptyState(emptyMessage);
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        children: sorted.take(5).toList().asMap().entries.map((entry) {
          final item = entry.value;

          return pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            decoration: pw.BoxDecoration(
              border: entry.key == sorted.take(5).length - 1
                  ? null
                  : const pw.Border(
                      bottom: pw.BorderSide(color: border),
                    ),
            ),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 20,
                  height: 20,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: PdfColor(0.86, 0.94, 0.96),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    '${entry.key + 1}',
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(width: 9),
                pw.Expanded(
                  child: pw.Text(
                    item.key,
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 9,
                    ),
                  ),
                ),
                pw.Text(
                  '${item.value} records',
                  style: pw.TextStyle(
                    color: muted,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  pw.Widget _episodeCard(
    Map<String, dynamic> episode,
    int number,
  ) {
    final date = _episodeDate(episode);
    final severity = _severity(episode);

    final symptoms = _stringList(episode['symptoms']);
    final triggers = _stringList(episode['triggers']);

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 11),
      padding: const pw.EdgeInsets.all(13),
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'EPISODE ${number.toString().padLeft(2, '0')}',
                style: pw.TextStyle(
                  color: cyan,
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              pw.Text(
                date == null
                    ? 'Date not recorded'
                    : DateFormat('dd MMM yyyy').format(date),
                style: pw.TextStyle(
                  color: muted,
                  fontSize: 8,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Text(
                'Severity: $severity / 10',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(width: 15),
              pw.Text(
                'Duration: ${_safeText(episode['duration'])}',
                style: pw.TextStyle(
                  color: muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          _detailLine('Symptoms', symptoms.join(', ')),
          _detailLine('Triggers', triggers.join(', ')),
          _detailLine('Notes', _safeText(episode['notes'])),
        ],
      ),
    );
  }

  pw.Widget _detailLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 58,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                color: navy,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value.isEmpty ? '-' : value,
              style: const pw.TextStyle(
                color: muted,
                fontSize: 8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _disclaimer() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(13),
      decoration: pw.BoxDecoration(
        color: PdfColor(0.94, 0.95, 0.99),
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'IMPORTANT HEALTH DISCLAIMER',
            style: pw.TextStyle(
              color: navy,
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.7,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'This document summarizes information entered by the user '
            'for personal tracking and wellness awareness. It is not a '
            'medical diagnosis, treatment recommendation or substitute '
            'for professional medical advice. Consult a qualified '
            'healthcare professional about medical concerns.',
            style: const pw.TextStyle(
              color: muted,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _emptyState(String message) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: light,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Text(
        message,
        style: const pw.TextStyle(
          color: muted,
          fontSize: 9,
        ),
      ),
    );
  }

  Map<String, int> _countValues(
    List<Map<String, dynamic>> episodes,
    String field,
  ) {
    final counts = <String, int>{};

    for (final episode in episodes) {
      for (final value in _stringList(episode[field])) {
        if (value.trim().isEmpty) continue;
        counts[value] = (counts[value] ?? 0) + 1;
      }
    }

    return counts;
  }

  List<String> _stringList(dynamic value) {
    if (value is! List) return [];

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Map<String, int> _monthlyCounts(
    List<Map<String, dynamic>> episodes,
  ) {
    final now = DateTime.now();
    final result = <String, int>{};

    for (var i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      result[DateFormat('MMM yy').format(month)] = 0;
    }

    for (final episode in episodes) {
      final date = _episodeDate(episode);
      if (date == null) continue;

      final key = DateFormat('MMM yy').format(
        DateTime(date.year, date.month, 1),
      );

      if (result.containsKey(key)) {
        result[key] = result[key]! + 1;
      }
    }

    return result;
  }

  Map<String, int> _severityGroups(
    List<Map<String, dynamic>> episodes,
  ) {
    final result = {
      'Mild (1-3)': 0,
      'Moderate (4-6)': 0,
      'High (7-8)': 0,
      'Severe (9-10)': 0,
    };

    for (final episode in episodes) {
      final value = _severity(episode);

      if (value >= 1 && value <= 3) {
        result['Mild (1-3)'] = result['Mild (1-3)']! + 1;
      } else if (value >= 4 && value <= 6) {
        result['Moderate (4-6)'] = result['Moderate (4-6)']! + 1;
      } else if (value >= 7 && value <= 8) {
        result['High (7-8)'] = result['High (7-8)']! + 1;
      } else if (value >= 9 && value <= 10) {
        result['Severe (9-10)'] = result['Severe (9-10)']! + 1;
      }
    }

    return result;
  }

  int _severity(Map<String, dynamic> episode) {
    final value = episode['severity'];

    if (value is num) return value.round();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? _episodeDate(Map<String, dynamic> episode) {
    final value = episode['date'] ?? episode['createdAt'];

    if (value is DateTime) return value;

    if (value != null) {
      try {
        final date = (value as dynamic).toDate();
        if (date is DateTime) return date;
      } catch (_) {
        return DateTime.tryParse(value.toString());
      }
    }

    return null;
  }

  String _trackingPeriod(List<Map<String, dynamic>> episodes) {
    final dates = episodes.map(_episodeDate).whereType<DateTime>().toList();

    if (dates.isEmpty) return '-';

    dates.sort();

    final first = DateFormat('MMM yy').format(dates.first);
    final last = DateFormat('MMM yy').format(dates.last);

    return first == last ? first : '$first - $last';
  }

  String _safeText(dynamic value) {
    if (value == null) return '-';

    final text = value.toString().trim();

    return text.isEmpty ? '-' : text;
  }
}
