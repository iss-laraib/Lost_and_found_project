import 'package:flutter/material.dart';


const List<String> kCategories = ['Electronics', 'Documents', 'Bags', 'Other'];

const List<String> kLocations = [
  'Library',
  'Cafeteria',
  'CS Department',
  'Sports Ground',
  'Hostel',
  'Admin Block',
  'Main Gate',
];

/// Extra option on the lost-report form when the student is unsure.
const String kUnknownLocation = 'Not sure';

/// Connections shown on the campus map.
const List<(String, String)> kCampusConnections = [
  ('Cafeteria', 'Main Gate'),
  ('Cafeteria', 'Hostel'),
  ('Cafeteria', 'Sports Ground'),
  ('Cafeteria', 'CS Department'),
  ('Main Gate', 'Admin Block'),
  ('CS Department', 'Admin Block'),
  ('CS Department', 'Library'),
];

/// Node positions on a 700 x 390 canvas (taken from the original SVG map).
const Map<String, Offset> kNodePositions = {
  'Cafeteria': Offset(115, 190),
  'Main Gate': Offset(280, 70),
  'Hostel': Offset(510, 90),
  'Sports Ground': Offset(590, 260),
  'CS Department': Offset(390, 320),
  'Admin Block': Offset(165, 300),
  'Library': Offset(390, 190),
};

const Size kMapCanvas = Size(700, 390);

class LocationInfo {
  const LocationInfo(this.emoji, this.caption, this.photo, this.c1, this.c2);
  final String emoji;
  final String caption;
  final String photo;
  final Color c1;
  final Color c2;
}

const Map<String, LocationInfo> kLocationInfo = {
  'Cafeteria': LocationInfo(
      '🍽️',
      'Dining and student gathering area',
      'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=900&q=80',
      Color(0xFFF59E0B),
      Color(0xFFEF6C57)),
  'Main Gate': LocationInfo(
      '🏛️',
      'Main entrance to the campus',
      'https://images.unsplash.com/photo-1562774053-701939374585?auto=format&fit=crop&w=900&q=80',
      Color(0xFF3B82F6),
      Color(0xFF1E3A8A)),
  'Hostel': LocationInfo(
      '🏠',
      'Student residence area',
      'https://images.unsplash.com/photo-1555854877-bab0e564b8d5?auto=format&fit=crop&w=900&q=80',
      Color(0xFF8B5CF6),
      Color(0xFF4C1D95)),
  'Sports Ground': LocationInfo(
      '⚽',
      'Outdoor games and activities',
      'https://images.unsplash.com/photo-1521412644187-c49fa049e84d?auto=format&fit=crop&w=900&q=80',
      Color(0xFF22C55E),
      Color(0xFF166534)),
  'CS Department': LocationInfo(
      '💻',
      'Computer science academic area',
      'https://images.unsplash.com/photo-1497366754035-f200968a6e72?auto=format&fit=crop&w=900&q=80',
      Color(0xFF06B6D4),
      Color(0xFF155E75)),
  'Admin Block': LocationInfo(
      '🏢',
      'University administration offices',
      'https://images.unsplash.com/photo-1497366811353-6870744d04b2?auto=format&fit=crop&w=900&q=80',
      Color(0xFF64748B),
      Color(0xFF1E293B)),
  'Library': LocationInfo(
      '📚',
      'Study and reading area',
      'https://images.unsplash.com/photo-1506880018603-83d5b814b5a6?auto=format&fit=crop&w=900&q=80',
      Color(0xFFD97706),
      Color(0xFF78350F)),
};

const Map<String, IconData> kCategoryIcons = {
  'Electronics': Icons.devices_other_rounded,
  'Documents': Icons.badge_rounded,
  'Bags': Icons.work_outline_rounded,
  'Other': Icons.category_rounded,
};
