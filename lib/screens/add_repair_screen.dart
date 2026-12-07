// lib/screens/add_repair_screen.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/pick_photo.dart';

import 'package:provider/provider.dart';

import '../state/journal_model.dart';
import '../state/record_form_model.dart';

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

  XFile? _photo;
  bool _picking = false;

  Future<void> _choosePhoto() async {
    setState(() => _picking = true);
    try {
      final photo = await pickPhoto(context);
      if (mounted && photo != null) {
        setState(() => _photo = photo);
      }
    } catch (_) {
      if (mounted) _formState.showError('Could not select a photo.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final record = {...?initialData, ..._values};
    record['cost'] = '\$${recordNumber(record['cost']!).toStringAsFixed(2)}';
    record['mileage'] =
        '${recordNumber(record['mileage']!).toStringAsFixed(1)} km';
    await _run(
      () =>
          context.read<JournalModel>().saveRecord(true, record, photo: _photo),
    );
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
                if (_photo != null)
                  Image.file(
                    File(_photo!.path),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Text('Photo is unavailable.'),
                  )
                else if (initialData?['photoUrl'] != null)
                  Image.network(
                    initialData!['photoUrl']!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Text('Photo is unavailable.'),
                  ),
                if (context.read<JournalModel>().photos != null)
                  OutlinedButton.icon(
                    onPressed: _busy || _picking ? null : _choosePhoto,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Choose receipt / part photo'),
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
                    if (!_busy && !_picking) _save();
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
