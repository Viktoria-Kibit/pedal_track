// lib/screens/repairs_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/journal_model.dart';
import 'record_details_screen.dart';

import 'add_repair_screen.dart';

class RepairsScreen extends StatefulWidget {
  const RepairsScreen({super.key});

  @override
  State<RepairsScreen> createState() => _RepairsScreenState();
}

class _RepairsScreenState extends State<RepairsScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalModel>();
    final records = journal.repairs.where((record) {
      final title = record['title']!.toLowerCase();
      return switch (_filter) {
        'Drivetrain' => RegExp(
          'chain|drivetrain|cassette|derailleur',
        ).hasMatch(title),
        'Tires' => RegExp('tire|tyre').hasMatch(title),
        'Brakes' => title.contains('brake'),
        _ => true,
      };
    }).toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Repairs',
          style: TextStyle(
            color: Color(0xFF1E1E1E),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Фільтри (Horizontal Scrollable Chips)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Drivetrain'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Tires'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Brakes'),
                  ],
                ),
              ),
            ),

            // Список ремонтів із відкриттям редагування за тап-івентом
            Expanded(
              child: journal.loading
                  ? const Center(child: CircularProgressIndicator())
                  : journal.error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(journal.error!),
                          TextButton(
                            onPressed: journal.load,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : records.isEmpty
                  ? const Center(child: Text('No records for this filter.'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: records.length,
                      itemBuilder: (context, index) {
                        final repair = records[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            // Перехід на екран у режимі редагування з передачею даних
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RecordDetailsScreen(
                                  repair: true,
                                  id: repair['id']!,
                                ),
                              ),
                            );
                          },
                          child: _buildRepairCard(
                            title: repair['title']!,
                            date: repair['date']!,
                            cost: repair['cost']!,
                            mileage: repair['mileage']!,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // Помаранчева плаваюча кнопка для створення нового запису
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddRepairScreen()),
          );
        },
        backgroundColor: const Color(0xFFFF6B00),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == label,
      showCheckmark: false,
      selectedColor: const Color(0xFFFF6B00),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: _filter == label ? Colors.white : const Color(0xFF757575),
      ),
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFE0E0E0))),
      onSelected: (_) => setState(() => _filter = label),
    );
  }

  Widget _buildRepairCard({
    required String title,
    required String date,
    required String cost,
    required String mileage,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F1F1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEECC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.build_outlined,
              color: Color(0xFFFF6B00),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF757575),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      cost,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E1E1E),
                      ),
                    ),
                    const Text(
                      ' • ',
                      style: TextStyle(color: Color(0xFF9E9E9E)),
                    ),
                    Text(
                      mileage,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
        ],
      ),
    );
  }
}
