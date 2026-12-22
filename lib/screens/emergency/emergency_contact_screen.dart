import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/data_service.dart';
import '../../widgets/glass_card.dart';
import '../settings/settings_screen.dart';

class EmergencyContactScreen extends StatefulWidget {
  const EmergencyContactScreen({super.key});

  @override
  State<EmergencyContactScreen> createState() => _EmergencyContactScreenState();
}

class _EmergencyContactScreenState extends State<EmergencyContactScreen> {
  String _phone = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadContact();
  }

  Future<void> _loadContact() async {
    try {
      final profile = await DataService().getProfile();

      if (!mounted) return;

      setState(() {
        _phone = (profile?['emergencyPhone'] ?? '').toString();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load contact: $e')),
      );
    }
  }

  Future<void> _callContact() async {
    if (_phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add an emergency contact first.'),
        ),
      );
      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: _phone.trim(),
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open the phone dialer.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open dialer: $e')),
      );
    }
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    ).then((_) => _loadContact());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 120),
      children: [
        Text(
          'Emergency Contact',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Keep someone you trust just one tap away.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 25),
        GlassCard(
          child: Column(
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                size: 65,
                color: colors.primary,
              ),
              const SizedBox(height: 18),
              Text(
                'Your Trusted Contact',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 18),
              if (_loading)
                CircularProgressIndicator(
                  color: colors.primary,
                )
              else
                Text(
                  _phone.isEmpty ? 'No contact saved' : _phone,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _callContact,
                  icon: const Icon(Icons.call),
                  label: const Text('Call Emergency Contact'),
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
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _openSettings,
                icon: Icon(
                  Icons.edit,
                  color: colors.primary,
                ),
                label: Text(
                  'Manage Contact',
                  style: TextStyle(color: colors.primary),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors.primary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GlassCard(
          child: Text(
            'Important: This feature opens your phone dialer using '
            'your saved contact number. It does not automatically '
            'call emergency services or send an alert.',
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
