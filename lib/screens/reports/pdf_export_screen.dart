import 'package:flutter/material.dart';

import '../../services/data_service.dart';
import '../../services/report_service.dart';
import '../../widgets/glass_card.dart';

class PdfExportScreen extends StatefulWidget {
  const PdfExportScreen({super.key});

  @override
  State<PdfExportScreen> createState() => _PdfExportScreenState();
}

class _PdfExportScreenState extends State<PdfExportScreen> {
  bool _loading = false;

  Future<void> _exportReport() async {
    setState(() {
      _loading = true;
    });

    try {
      final snapshot = await DataService().watch('episodes').first;

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No migraine episodes found to export.'),
          ),
        );
        return;
      }

      final episodes = snapshot.docs.map((doc) => doc.data()).toList();

      await ReportService().createEpisodeReport(episodes);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report generation failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 120),
      children: [
        Text(
          'Your Health Report',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Turn your migraine tracking history into a PDF.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 25),
        GlassCard(
          child: Column(
            children: [
              Icon(
                Icons.picture_as_pdf_rounded,
                size: 75,
                color: colors.primary,
              ),
              const SizedBox(height: 18),
              Text(
                'MigraineMate Health Summary',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your report includes recorded episodes, severity, '
                'duration, symptoms, triggers and notes.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _exportReport,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    _loading ? 'Generating Report...' : 'Generate PDF Report',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    disabledBackgroundColor:
                        colors.onSurface.withValues(alpha: 0.12),
                    disabledForegroundColor: colors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              if (_loading) ...[
                const SizedBox(height: 16),
                CircularProgressIndicator(
                  color: colors.primary,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        GlassCard(
          child: Text(
            'Your report is a personal tracking summary. '
            'It is not a medical diagnosis and does not replace '
            'professional medical advice.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}
