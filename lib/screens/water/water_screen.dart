import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/data_service.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final DataService _dataService = DataService();

  int _goalMl = 2000;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadGoal() async {
    try {
      final profile = await _dataService.getProfile();
      final savedGoal = profile?['hydrationGoalMl'];

      if (mounted && savedGoal is num && savedGoal > 0) {
        setState(() => _goalMl = savedGoal.toInt());
      }
    } catch (_) {
      // Keep the default goal if the profile cannot be loaded.
    }
  }

  Future<void> _saveGoal(int goal) async {
    if (goal < 250 || goal > 10000) return;

    setState(() => _saving = true);

    try {
      await _dataService.updateProfile({
        'hydrationGoalMl': goal,
      });

      if (!mounted) return;

      setState(() {
        _goalMl = goal;
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily water goal updated.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save your goal: $error'),
        ),
      );
    }
  }

  Future<void> _addWater(int amount) async {
    if (_saving || amount <= 0) return;

    setState(() => _saving = true);

    try {
      await _dataService.add('hydration', {
        'amountMl': amount,
        'dateKey': _todayKey,
      });

      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$amount ml of water recorded!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not record water: $error'),
        ),
      );
    }
  }

  Future<void> _addCustomWater() async {
    final controller = TextEditingController();

    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add water intake'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount in ml',
              hintText: 'For example, 300',
              suffixText: 'ml',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(
                  controller.text.trim(),
                );

                if (value == null || value < 1 || value > 3000) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter an amount between 1 and 3000 ml.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (amount != null) {
      await _addWater(amount);
    }
  }

  Future<void> _changeGoal() async {
    final controller = TextEditingController(
      text: _goalMl.toString(),
    );

    final goal = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Daily water goal'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Daily goal in ml',
              suffixText: 'ml',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(
                  controller.text.trim(),
                );

                if (value == null || value < 250 || value > 10000) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Choose a goal between 250 and 10000 ml.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Save goal'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (goal != null) {
      await _saveGoal(goal);
    }
  }

  Future<void> _deleteEntry(String id) async {
    try {
      await _dataService.delete('hydration', id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Water entry deleted.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete entry: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'Water Reminder',
            style: TextStyle(
              color: Color(0xFF39D9E8),
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: const Color(0xFF39D9E8),
          iconTheme: const IconThemeData(
            color: Color(0xFF39D9E8),
          ),
          centerTitle: false,
        ),
        body: SafeArea(
          top: false,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _dataService.watch('hydration'),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Unable to load your water records.',
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final allEntries = snapshot.data?.docs ?? [];

              final todayEntries = allEntries.where((doc) {
                return doc.data()['dateKey'] == _todayKey;
              }).toList();

              final totalMl = todayEntries.fold<int>(
                0,
                (total, doc) {
                  final amount = doc.data()['amountMl'];
                  return total + (amount is num ? amount.toInt() : 0);
                },
              );

              final progress = (totalMl / _goalMl).clamp(0.0, 1.0);
              final remaining = (_goalMl - totalMl).clamp(0, _goalMl);

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 35),
                children: [
                  const Text(
                    'Stay hydrated, one glass at a time.',
                    style: TextStyle(
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 20),
                  GlassCard(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.water_drop_rounded,
                          color: Color(0xFF39D9E8),
                          size: 52,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '$totalMl ml',
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF39D9E8),
                          ),
                        ),
                        Text(
                          'of $_goalMl ml daily goal',
                          style: const TextStyle(),
                        ),
                        const SizedBox(height: 20),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 13,
                            backgroundColor: Colors.white12,
                            color: const Color(0xFF39D9E8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${(progress * 100).round()}% completed',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          remaining == 0
                              ? 'Daily goal reached. Great job!'
                              : '$remaining ml remaining to reach your goal.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(),
                        ),
                        const SizedBox(height: 14),
                        TextButton.icon(
                          onPressed: _saving ? null : _changeGoal,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Change daily goal'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Add your water intake',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _WaterButton(
                          amount: 150,
                          onTap: () => _addWater(150),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _WaterButton(
                          amount: 250,
                          onTap: () => _addWater(250),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _WaterButton(
                          amount: 350,
                          onTap: () => _addWater(350),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _addCustomWater,
                    icon: const Icon(Icons.add),
                    label: const Text('Enter custom amount'),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    "Today's intake history",
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (todayEntries.isEmpty)
                    const GlassCard(
                      child: Text(
                        'No water intake recorded today. '
                        'Add your first glass above!',
                        style: TextStyle(),
                      ),
                    )
                  else
                    ...todayEntries.map((doc) {
                      final amount = doc.data()['amountMl'] ?? 0;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: GlassCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.water_drop_outlined,
                                color: Color(0xFF39D9E8),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '$amount ml',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete entry',
                                onPressed: () => _deleteEntry(doc.id),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 15),
                  const Text(
                    'Your water goal is a personal tracking target, '
                    'not a medical prescription. Hydration needs vary '
                    'from person to person.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WaterButton extends StatelessWidget {
  final int amount;
  final VoidCallback onTap;

  const _WaterButton({
    required this.amount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF173D50),
        foregroundColor: const Color(0xFF72E7F4),
        padding: const EdgeInsets.symmetric(vertical: 17),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.water_drop_outlined),
          const SizedBox(height: 5),
          Text('$amount ml'),
        ],
      ),
    );
  }
}
