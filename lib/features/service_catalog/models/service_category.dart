import 'package:flutter/material.dart';

/// The four catalog categories. [group] is the broader label used by the
/// filter chips (Tax, Identity, Transport, Municipal).
enum ServiceCategory {
  pan(
    id: 'pan',
    title: 'PAN Services',
    group: 'Tax',
    icon: Icons.receipt_long_outlined,
  ),
  passport(
    id: 'passport',
    title: 'Passport Services',
    group: 'Identity',
    icon: Icons.menu_book_outlined,
  ),
  drivingLicense(
    id: 'driving_license',
    title: 'Driving License Services',
    group: 'Transport',
    icon: Icons.directions_car_outlined,
  ),
  ward(
    id: 'ward',
    title: 'Ward Services',
    group: 'Municipal',
    icon: Icons.location_city_outlined,
  );

  const ServiceCategory({
    required this.id,
    required this.title,
    required this.group,
    required this.icon,
  });

  /// Value stored in Firestore.
  final String id;
  final String title;
  final String group;
  final IconData icon;

  static ServiceCategory? fromId(String? id) {
    for (final c in ServiceCategory.values) {
      if (c.id == id) return c;
    }
    return null;
  }
}
