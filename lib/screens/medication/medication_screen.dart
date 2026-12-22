import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/data_service.dart';
import '../../widgets/glass_card.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  Future<void> _showMedicationDialog({
    String? id,
    String? initialName,
    String? initialDose,
  }) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return _MedicationDialog(
          initialName: initialName ?? '',
          initialDose: initialDose ?? '',
          isEditing: id != null,
        );
      },
    );

    if (!mounted || result == null) return;

    try {
      if (id == null) {
        await DataService().add('medications', result);
      } else {
        await DataService().update('medications', id, result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            id == null
                ? 'Medication added successfully'
                : 'Medication updated successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save medication: $e'),
        ),
      );
    }
  }

  Future<void> _deleteMedication(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete medication?'),
        content: Text('Are you sure you want to delete $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await DataService().delete('medications', id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medication deleted')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete medication: $e')),
      );
    }
  }

  Widget _emptyState() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            const Icon(
              Icons.medication_outlined,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'No medications added yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add your medication details to keep them organized.',
              textAlign: TextAlign.center,
              style: TextStyle(),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _showMedicationDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add medication'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medication Tracker'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.medication, size: 28),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Manage your medications',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Keep your medication names and dosage instructions '
                  'in one place.',
                  style: TextStyle(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _showMedicationDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add new medication'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Your Medications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: DataService().watch('medications'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return GlassCard(
                  child: Text(
                    'Unable to load medications: ${snapshot.error}',
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                );
              }

              final medications = snapshot.data?.docs ?? [];

              if (medications.isEmpty) {
                return _emptyState();
              }

              return Column(
                children: medications.map((document) {
                  final data = document.data();
                  final name = data['name']?.toString() ?? '';
                  final dose = data['dose']?.toString() ?? '';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0x2639D9E8),
                            child: Icon(
                              Icons.medication,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  dose,
                                  style: const TextStyle(),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit medication',
                            onPressed: () => _showMedicationDialog(
                              id: document.id,
                              initialName: name,
                              initialDose: dose,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete medication',
                            onPressed: () => _deleteMedication(
                              document.id,
                              name,
                            ),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MedicationDialog extends StatefulWidget {
  final String initialName;
  final String initialDose;
  final bool isEditing;

  const _MedicationDialog({
    required this.initialName,
    required this.initialDose,
    required this.isEditing,
  });

  @override
  State<_MedicationDialog> createState() => _MedicationDialogState();
}

class _MedicationDialogState extends State<_MedicationDialog> {
  late final TextEditingController nameController;
  late final TextEditingController doseController;

  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.initialName,
    );

    doseController = TextEditingController(
      text: widget.initialDose,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    doseController.dispose();
    super.dispose();
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(context, {
      'name': nameController.text.trim(),
      'dose': doseController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEditing ? 'Edit medication' : 'Add medication',
      ),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Medication name',
                hintText: 'e.g. Paracetamol',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter medication name';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: doseController,
              decoration: const InputDecoration(
                labelText: 'Dose / instructions',
                hintText: 'e.g. 500 mg',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter dose or instructions';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.isEditing ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}
