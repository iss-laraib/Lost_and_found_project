import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _toDate(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  return null;
}

int _toInt(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
String _str(Object? v) => v is String ? v : '';

/// A found item registered by the administration. Firestore: items/{id}
class FoundItem {
  const FoundItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.date,
    required this.description,
    this.pending = false,
  });

  final int id;
  final String name;
  final String category;
  final String location;
  final String date; // yyyy-MM-dd
  final String description;
  final bool pending; // true when a claim is waiting for review

  DateTime get dateValue => DateTime.tryParse(date) ?? DateTime(2000);

  factory FoundItem.fromMap(Map<String, dynamic> m) => FoundItem(
        id: _toInt(m['id']),
        name: _str(m['name']),
        category: _str(m['category']),
        location: _str(m['location']),
        date: _str(m['date']),
        description: _str(m['description']),
        pending: m['pending'] == true,
      );

  /// Fields stored in Firestore (without bookkeeping fields).
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'location': location,
        'date': date,
        'description': description,
        'pending': pending,
      };
}

/// Ownership claim submitted by a student. Firestore: claims/{itemId}
/// (document id = item id, so each item can only have one pending claim).
class Claim {
  const Claim({
    required this.itemId,
    required this.name,
    required this.studentId,
    required this.contact,
    this.createdAt,
  });

  final int itemId;
  final String name;
  final String studentId;
  final String contact;
  final DateTime? createdAt;

  factory Claim.fromMap(Map<String, dynamic> m) => Claim(
        itemId: _toInt(m['itemId']),
        name: _str(m['name']),
        studentId: _str(m['studentId']),
        contact: _str(m['contact']),
        createdAt: _toDate(m['createdAt']),
      );
}

/// Completed handover. Firestore: history/{autoId}
class Handover {
  const Handover({
    required this.id,
    required this.item,
    required this.student,
    required this.studentId,
    required this.contact,
    this.date,
  });

  final String id;
  final FoundItem item;
  final String student;
  final String studentId;
  final String contact;
  final DateTime? date;

  factory Handover.fromDoc(String id, Map<String, dynamic> m) => Handover(
        id: id,
        item: FoundItem.fromMap(Map<String, dynamic>.from(m['item'] as Map? ?? const {})),
        student: _str(m['student']),
        studentId: _str(m['studentId']),
        contact: _str(m['contact']),
        date: _toDate(m['date']),
      );
}

enum ReportStatus { open, matched, closed }

ReportStatus _status(Object? v) => ReportStatus.values.firstWhere(
      (s) => s.name == v,
      orElse: () => ReportStatus.open,
    );

/// A student's report of an item they have LOST. Firestore: lostReports/{autoId}
class LostReport {
  const LostReport({
    required this.id,
    required this.itemName,
    required this.category,
    required this.location,
    required this.dateLost,
    required this.description,
    required this.reporterName,
    required this.studentId,
    required this.contact,
    required this.status,
    this.adminNote = '',
    this.type = 'lost',
    this.matchedItemId,
    this.createdAt,
  });

  final String id;
  final String itemName;
  final String category;
  final String location;
  final String dateLost; // yyyy-MM-dd
  final String description;
  final String reporterName;
  final String studentId;
  final String contact;
  final ReportStatus status;
  final String adminNote;
  final String type; // 'lost' or 'found'
  final int? matchedItemId;
  final DateTime? createdAt;

  factory LostReport.fromDoc(String id, Map<String, dynamic> m) => LostReport(
        id: id,
        itemName: _str(m['itemName']),
        category: _str(m['category']),
        location: _str(m['location']),
        dateLost: _str(m['dateLost']),
        description: _str(m['description']),
        reporterName: _str(m['reporterName']),
        studentId: _str(m['studentId']),
        contact: _str(m['contact']),
        status: _status(m['status']),
        adminNote: _str(m['adminNote']),
        type: m['type'] == 'found' ? 'found' : 'lost',
        matchedItemId: m['matchedItemId'] == null ? null : _toInt(m['matchedItemId']),
        createdAt: _toDate(m['createdAt']),
      );
}

/// Recently-found board entry.
class RecentEntry {
  const RecentEntry(this.id, this.name);
  final int id;
  final String name;

  factory RecentEntry.fromMap(Map m) => RecentEntry(_toInt(m['id']), _str(m['name']));
  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

/// Shared public counters. Firestore: meta/board
class Board {
  const Board({this.nextItemId = 106, this.handovers = 0, this.recent = const []});

  final int nextItemId;
  final int handovers;
  final List<RecentEntry> recent;

  factory Board.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const Board();
    final raw = m['recent'];
    return Board(
      nextItemId: _toInt(m['nextItemId'], 106),
      handovers: _toInt(m['handovers']),
      recent: raw is List ? raw.whereType<Map>().map(RecentEntry.fromMap).toList() : const [],
    );
  }
}
