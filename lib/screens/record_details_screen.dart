import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/journal_model.dart';
import '../core/widgets/custom_button.dart';
import 'add_ride_screen.dart';
import 'add_repair_screen.dart';

class RecordDetailsScreen extends StatelessWidget {
  const RecordDetailsScreen({
    super.key,
    required this.repair,
    required this.id,
  });
  final bool repair;
  final String id;

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalModel>();
    final records = repair ? journal.repairs : journal.rides;
    final matches = records.where((record) => record['id'] == id);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record')),
        body: const Center(child: Text('This record has been deleted.')),
      );
    }
    final record = matches.first;
    final fields = repair
        ? {
            'date': 'Date',
            'title': 'Repair type',
            'cost': 'Cost (USD)',
            'mileage': 'Mileage (km)',
            'notes': 'Notes',
          }
        : {
            'date': 'Date',
            'distance': 'Distance (km)',
            'duration': 'Duration',
            if (record['route']?.isNotEmpty == true) 'route': 'Route',
            'notes': 'Notes',
          };
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(title: Text(repair ? 'Repair Details' : 'Ride Details')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            repair ? Icons.build_outlined : Icons.directions_bike,
            size: 56,
            color: const Color(0xFFFF6B00),
          ),
          const SizedBox(height: 24),
          if (repair && record['photoUrl'] != null)
            Image.network(
              record['photoUrl']!,
              height: 200,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Text('Photo is unavailable.'),
            ),
          for (final field in fields.entries)
            Card(
              child: ListTile(
                title: Text(field.value),
                subtitle: Text(
                  record[field.key]?.isNotEmpty == true
                      ? record[field.key]!
                      : '—',
                ),
              ),
            ),
          const SizedBox(height: 24),
          CustomButton(
            text: 'Edit',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => repair
                      ? AddRepairScreen(initialData: record)
                      : AddRideScreen(initialData: record),
                ),
              );
              if (!context.mounted) return;
              final remaining = repair ? journal.repairs : journal.rides;
              if (!remaining.any((item) => item['id'] == id)) {
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }
}
