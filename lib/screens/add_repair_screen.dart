// lib/screens/add_repair_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/journal_model.dart';

import '../core/record_validators.dart';
import '../core/widgets/delete_confirmation_dialog.dart';
import '../core/widgets/custom_button.dart';

class AddRepairScreen extends StatefulWidget {
  final Map<String, String>? initialData;

  const AddRepairScreen({super.key, this.initialData});

  @override
  State<AddRepairScreen> createState() => _AddRepairScreenState();
}

class _AddRepairScreenState extends State<AddRepairScreen> {
  final _formKey = GlobalKey<FormState>();
  Map<String, String>? get initialData => widget.initialData;
  bool get isEditing => initialData != null;

  final Map<String, String> _values = {};
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final record = {...?initialData, ..._values};
    record['cost'] = '\$${recordNumber(record['cost']!).toStringAsFixed(2)}';
    record['mileage'] =
        '${recordNumber(record['mileage']!).toStringAsFixed(1)} km';
    await _run(() => context.read<JournalModel>().saveRecord(true, record));
  }

  Future<void> _run(Future<void> Function() operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save changes. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E1E1E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'Update Repair' : 'Add Repair',
          style: const TextStyle(
            color: Color(0xFF1E1E1E),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabeledTextField(
                  label: 'Date',
                  field: 'date',
                  hint: 'Sep 29, 2026',
                  initialValue: initialData?['date'],
                  prefixIcon: Icons.calendar_today_outlined,
                  validator: validateRecordDate,
                ),
                const SizedBox(height: 20),

                _buildLabeledTextField(
                  label: 'Repair Type',
                  field: 'title',
                  hint: 'e.g. Chain Replacement',
                  initialValue: initialData?['title'],
                  prefixIcon: Icons.build_outlined,
                  validator: (value) =>
                      requiredRecordValue(value, "Enter the repair type."),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cost (\$)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF424242),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildSimpleTextField(
                            hint: 'e.g. 45.00',
                            field: 'cost',
                            validator: validateRecordNumber,
                            initialValue: initialData?['cost']?.replaceAll(
                              '\$',
                              '',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mileage (km)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF424242),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildSimpleTextField(
                            hint: 'e.g. 1,250',
                            field: 'mileage',
                            validator: (value) =>
                                validateRecordNumber(value, unit: 'km'),
                            initialValue: initialData?['mileage'],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                const Text(
                  'Upload Receipt / Part Photo',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF424242),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: const DecorationImage(
                      image: NetworkImage(
                        'https://images.unsplash.com/photo-1576435728678-68ce0f6eb293?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80',
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.black.withValues(alpha: 0.4),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          color: Colors.white,
                          size: 36,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Change Photo',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Notes',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF424242),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  maxLines: 4,
                  onSaved: (value) => _values['notes'] = value?.trim() ?? '',
                  initialValue:
                      initialData?['notes'] ??
                      (isEditing ? 'Some notes about repair' : null),
                  decoration: InputDecoration(
                    hintText: 'Write any extra maintenance notes...',
                    hintStyle: const TextStyle(color: Color(0xFF9E9E9E)),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFFF6B00)),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                if (_error != null)
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                if (_busy) const LinearProgressIndicator(),
                // Головна кнопка дії
                CustomButton(
                  text: isEditing ? 'Update Repair' : 'Save Repair',
                  onPressed: () {
                    if (!_busy) _save();
                  },
                ),

                // Кнопка видалення для режиму редагування
                if (isEditing) ...[
                  const SizedBox(height: 12),
                  CustomButton(
                    text: 'Delete',
                    backgroundColor: const Color(0xFFBEBEBE),
                    textColor: Colors.white,
                    onPressed: () async {
                      if (_busy) return;
                      final confirmed = await showDeleteConfirmationDialog(
                        context,
                      );
                      if (confirmed == true && context.mounted) {
                        await _run(
                          () => context.read<JournalModel>().deleteRecord(
                            true,
                            initialData!['id']!,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledTextField({
    required String label,
    required String hint,
    required String field,
    String? initialValue,
    IconData? prefixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      initialValue: initialValue,
      validator: validator,
      onSaved: (value) => _values[field] = value?.trim() ?? '',
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: const Color(0xFF757575))
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF6B00)),
        ),
      ),
    );
  }

  Widget _buildSimpleTextField({
    required String hint,
    required String field,
    String? initialValue,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      initialValue: initialValue,
      validator: validator,
      onSaved: (value) => _values[field] = value?.trim() ?? '',
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9E9E9E)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF6B00)),
        ),
      ),
    );
  }
}
