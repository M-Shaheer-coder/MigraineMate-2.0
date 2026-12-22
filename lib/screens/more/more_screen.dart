import '../../features/steps/steps.dart';
import '../../services/data_service.dart';
import 'package:flutter/material.dart';
import '../auth/auth_gate.dart';

import '../../services/auth_service.dart';
import '../../widgets/glass_card.dart';
import '../../studio/routes.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;

    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign out?'),
          content: const Text(
            'Are you sure you want to sign out of MigraineMate?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (shouldSignOut != true || !mounted) return;

    setState(() {
      _signingOut = true;
    });

    try {
      await AuthService().logout();

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const AuthGate(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign out failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _signingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      children: [
        const Text(
          'More Tools',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage your wellness tools and preferences.',
        ),
        const SizedBox(height: 22),

        if (StepScope.of(context) case final StepTracker tracker)
          ListTile(
              leading: const Icon(Icons.directions_walk),
              title: const Text('Step counter'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => StepCard.show(context, tracker)),
        for (final k in destinations.keys)
          GlassCard(
              padding: const EdgeInsets.all(6),
              onTap: () => go(context, k),
              child: ListTile(
                  leading: Icon(destinations[k]!.$1),
                  title: Text(k),
                  trailing: const Icon(Icons.chevron_right))),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            icon: const Icon(Icons.fingerprint),
            label: const Text('Manage startup lock'),
            onPressed: () async {
              try {
                final key = 'lock-${DataService().uid}';
                final p = await SharedPreferences.getInstance();
                final enable = !(p.getBool(key) ?? false);
                final ok = await LocalAuthentication().authenticate(
                    localizedReason: enable
                        ? 'Enable device unlock on startup'
                        : 'Disable the startup lock');
                if (ok) {
                  await p.setBool(key, enable);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(enable
                            ? 'Startup lock enabled.'
                            : 'Startup lock disabled.')));
                  }
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Device authentication unavailable.')));
                }
              }
            }),
        const SizedBox(height: 14),

        const GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A gentle reminder',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'MigraineMate helps you record patterns and '
                'manage wellness information. It does not replace '
                'professional medical advice.',
                style: TextStyle(
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Sign Out
        _Tile(
          icon: Icons.logout_rounded,
          title: _signingOut ? 'Signing Out...' : 'Sign Out',
          subtitle: _signingOut ? 'Please wait' : 'Sign out of your account',
          onTap: _signingOut ? null : _signOut,
        ),

        if (_signingOut) ...[
          const SizedBox(height: 12),
          const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF39D9E8),
            ),
          ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: onTap,
        child: GlassCard(
          child: Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF39D9E8),
                size: 27,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Color(0xFF39D9E8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
