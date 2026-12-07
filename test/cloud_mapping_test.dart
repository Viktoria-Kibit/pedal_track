import 'package:flutter_test/flutter_test.dart';
import 'package:pedal_track/data/firestore_journal_repository.dart';

void main() {
  test('ride keeps its ID, calendar date, route and numeric values', () {
    final ride = Ride.fromForm({
      'date': 'Sep 29, 2026',
      'distance': '45.2 km',
      'hours': '1',
      'minutes': '15',
      'route': 'Park loop',
    });
    expect(ride.fields['date'], '2026-09-29');
    expect(ride.fields['distanceKm'], 45.2);
    expect(ride.fields['durationMinutes'], 75);
    final form = Ride.toForm('ride-1', ride.fields);
    expect(form['id'], 'ride-1');
    expect(form['route'], 'Park loop');
    expect(form['duration'], '1h 15m');
  });

  test('repair preserves its photo URL and keeps cost and mileage numeric', () {
    const url = 'https://example.com/photo.jpg';
    final repair = Repair.fromForm({
      'date': '2026-09-29',
      'title': 'Chain Replacement',
      'cost': r'$45.00',
      'mileage': '1,250 km',
      'photoUrl': url,
    });
    expect(repair.fields['costUsd'], 45.0);
    expect(repair.fields['mileageKm'], 1250.0);
    final form = Repair.toForm('repair-1', repair.fields);
    expect(form['photoUrl'], url);
    expect(form['id'], 'repair-1');
  });
}
