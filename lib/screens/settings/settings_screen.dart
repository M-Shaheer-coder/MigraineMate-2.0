import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/data_service.dart';
import '../../widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _comfort = false;
  bool _loaded = false;
  bool _saving = false;

  final TextEditingController _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await ThemeController.load();

      final profile = await DataService().getProfile();

      if (!mounted) return;

      setState(() {
        _comfort = ThemeController.comfortMode.value;
        _phone.text = (profile?['emergencyPhone'] ?? '').toString();
        _loaded = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loaded = true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load settings: $e')),
      );
    }
  }

  Future<void> _toggle(bool value) async {
    await ThemeController.setComfortMode(value);

    if (!mounted) return;

    setState(() => _comfort = value);
  }

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await DataService().updateProfile({
        'emergencyPhone': _phone.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save settings: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
      ),
      body: !_loaded
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'PERSONAL EXPERIENCE',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                    color: ComfortColors.purple,
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Comfort Mode',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _comfort
                          ? 'Calmer colors are enabled.'
                          : 'Use the original Aurora appearance.',
                    ),
                    secondary: Icon(
                      Icons.spa_rounded,
                      color: _comfort ? ComfortColors.cyan : AppColors.cyan,
                    ),
                    value: _comfort,
                    onChanged: _toggle,
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.emergency_rounded,
                            color: Colors.redAccent,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Emergency Contact',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Save a phone number that you can use '
                        'when you need assistance.',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Emergency phone number',
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _saving ? 'Saving...' : 'Save Settings',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Comfort Mode changes the app theme colors. '
                  'Some individually styled screens may retain '
                  'their own Aurora colors.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
    );
  }
}
