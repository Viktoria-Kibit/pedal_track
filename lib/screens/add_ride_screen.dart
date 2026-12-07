// lib/screens/add_ride_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/journal_model.dart';
import '../state/record_form_model.dart';

import '../core/record_validators.dart';
import '../core/widgets/delete_confirmation_dialog.dart';
import '../core/widgets/custom_button.dart';

class AddRideScreen extends StatefulWidget {
  final Map<String, String>? initialData;

  const AddRideScreen({super.key, this.initialData});

  @override
  State<AddRideScreen> createState() => _AddRideScreenState();
}

class _AddRideScreenState extends State<AddRideScreen> {
  final _formKey = GlobalKey<FormState>();
  Map<String, String>? get initialData => widget.initialData;
  bool get isEditing => initialData != null;

  final Map<String, String> _values = {};
  final _formState = RecordFormModel();
  bool get _busy => _formState.busy;
  String? get _error => _formState.error;

  @override
  void initState() {
    super.initState();
    _formState.addListener(_refreshForm);
  }

  void _refreshForm() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _formState.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final record = {...?initialData, ..._values};
    record['distance'] =
        '${recordNumber(record['distance']!).toStringAsFixed(1)} km';
    final hours = recordNumber(
      record['hours']!.isEmpty ? '0' : record['hours']!,
    );
    final minutes = recordNumber(
      record['minutes']!.isEmpty ? '0' : record['minutes']!,
    );
    if (hours * 60 + minutes <= 0) {
      _formState.showError('Enter a duration greater than zero.');
      return;
    }
    record['hours'] = hours.toInt().toString();
    record['minutes'] = minutes.toInt().toString();
    record['duration'] = '${hours.toInt()}h ${minutes.toInt()}m';
    await _run(() => context.read<JournalModel>().saveRecord(false, record));
  }

  Future<void> _run(Future<void> Function() operation) async {
    final success = await _formState.run(operation);
    if (mounted && success) Navigator.pop(context);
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
          isEditing ? 'Update Ride' : 'Add Ride',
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
                  label: 'Distance',
                  field: 'distance',
                  hint: 'e.g. 45 km',
                  initialValue: initialData?['distance'],
                  prefixIcon: Icons.route_outlined,
                  validator: (value) =>
                      validateRecordNumber(value, unit: "km", minimum: 0.01),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Duration',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF424242),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildSimpleTextField(
                        hint: 'h',
                        field: 'hours',
                        initialValue:
                            initialData?['hours'] ?? (isEditing ? '2 h' : null),
                        prefixIcon: Icons.access_time,
                        validator: (value) => validateRecordNumber(
                          value,
                          unit: "h",
                          optional: true,
                          whole: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildSimpleTextField(
                        hint: 'min',
                        field: 'minutes',
                        initialValue:
                            initialData?['minutes'] ??
                            (isEditing ? '27 min' : null),
                        validator: (value) => validateRecordNumber(
                          value,
                          unit: 'min',
                          maximum: 59,
                          optional: true,
                          whole: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                _buildLabeledTextField(
                  label: 'Route (optional)',
                  field: 'route',
                  hint: 'e.g. Park loop',
                  initialValue: initialData?['route'],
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
                      (isEditing ? 'Some notes about ride' : null),
                  decoration: InputDecoration(
                    hintText: 'Add ride notes...',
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
                  text: isEditing ? 'Update Ride' : 'Save Ride',
                  onPressed: () {
                    if (!_busy) _save();
                  },
                ),

                // Кнопка видалення (з'являється лише в режимі редагування)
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
                            false,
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
    IconData? prefixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      initialValue: initialValue,
      validator: validator,
      onSaved: (value) => _values[field] = value?.trim() ?? '',
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9E9E9E)),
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
}
