import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';

/// Error with a message that is safe to show to the user.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef DocRef = DocumentReference<Map<String, dynamic>>;

/// All reads and writes to Cloud Firestore go through this class.
///
/// Collections:
///   items/{itemId}        found items (public read, admin write)
///   claims/{itemId}       ownership claims (public create, admin read/write)
///   history/{autoId}      completed handovers (admin only)
///   lostReports/{autoId}  lost-item reports (public create + get by id, admin list/write)
///   meta/board            counters + recently-found board (public read, admin write)
///   admins/{uid}          marks which Firebase Auth users are administrators
class Repository {
  Repository._();
  static final Repository instance = Repository._();

  final FirebaseFirestore db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get items => db.collection('items');
  CollectionReference<Map<String, dynamic>> get claims => db.collection('claims');
  CollectionReference<Map<String, dynamic>> get history => db.collection('history');
  CollectionReference<Map<String, dynamic>> get lostReports => db.collection('lostReports');
  DocRef get board => db.collection('meta').doc('board');

  // ---------------------------------------------------------------- streams

  Stream<List<FoundItem>> watchItems() =>
      items.orderBy('id').snapshots().map((s) => s.docs.map((d) => FoundItem.fromMap(d.data())).toList());

  Stream<Board> watchBoard() => board.snapshots().map((d) => Board.fromMap(d.data()));

  Stream<List<Claim>> watchClaims() =>
      claims.orderBy('createdAt').snapshots().map((s) => s.docs.map((d) => Claim.fromMap(d.data())).toList());

  Stream<List<Handover>> watchHistory() =>
      history.orderBy('date').snapshots().map((s) => s.docs.map((d) => Handover.fromDoc(d.id, d.data())).toList());

  Stream<List<LostReport>> watchLostReports() => lostReports
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => LostReport.fromDoc(d.id, d.data())).toList());

  // ---------------------------------------------------------- public writes

  /// Student submits an ownership claim. The claim document id is the item id,
  /// so Firestore itself rejects a second claim for the same item.
  Future<void> submitClaim({
    required int itemId,
    required String name,
    required String studentId,
    required String contact,
  }) async {
    final itemRef = items.doc('$itemId');
    final snap = await itemRef.get();
    if (!snap.exists) throw AppException('That item is not currently available.');
    if (snap.data()?['pending'] == true) {
      throw AppException('A claim for this item is already awaiting review.');
    }
    final batch = db.batch();
    batch.set(claims.doc('$itemId'), {
      'itemId': itemId,
      'name': name,
      'studentId': studentId,
      'contact': contact,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(itemRef, {'pending': true});
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw AppException('A claim for this item is already awaiting review.');
      }
      rethrow;
    }
  }

  /// Student reports a LOST item to the administration. Returns the reference.
  Future<String> submitLostReport({
    required String type,
    required String itemName,
    required String category,
    required String location,
    required String dateLost,
    required String description,
    required String reporterName,
    required String studentId,
    required String contact,
  }) async {
    final ref = await lostReports.add({
      'type': type,
      'itemName': itemName,
      'category': category,
      'location': location,
      'dateLost': dateLost,
      'description': description,
      'reporterName': reporterName,
      'studentId': studentId,
      'contact': contact,
      'status': ReportStatus.open.name,
      'adminNote': '',
      'matchedItemId': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Student checks the status of their report using its reference code.
  Future<LostReport?> trackLostReport(String reference) async {
    final id = reference.trim();
    if (id.isEmpty || id.contains('/')) return null;
    try {
      final snap = await lostReports.doc(id).get();
      if (!snap.exists) return null;
      return LostReport.fromDoc(snap.id, snap.data()!);
    } on FirebaseException {
      return null;
    }
  }

  // ----------------------------------------------------------- admin writes

  List<Map<String, dynamic>> _pushRecent(Board b, RecentEntry entry) {
    final recent = [...b.recent, entry];
    final latest = recent.length > 8 ? recent.sublist(recent.length - 8) : recent;
    return latest.map((e) => e.toMap()).toList();
  }

  /// Registers a found item and returns its new numeric id.
  Future<int> addItem({
    required String name,
    required String category,
    required String location,
    required String date,
    required String description,
  }) async {
    final result = await db.runTransaction<(int, Map<String, dynamic>?)>((tx) async {
      final b = await tx.get(board);
      final before = b.data();
      final current = Board.fromMap(before);
      final id = current.nextItemId;
      tx.set(items.doc('$id'), {
        ...FoundItem(
          id: id,
          name: name,
          category: category,
          location: location,
          date: date,
          description: description,
        ).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(
        board,
        {'nextItemId': id + 1, 'recent': _pushRecent(current, RecentEntry(id, name))},
        SetOptions(merge: true),
      );
      return (id, before);
    });
    return result.$1;
  }

  Future<void> updateItem(FoundItem updated) async {
    final ref = items.doc('${updated.id}');
    final b = Board.fromMap((await board.get()).data());
    final batch = db.batch();
    batch.update(ref, {
      'name': updated.name,
      'category': updated.category,
      'location': updated.location,
      'date': updated.date,
      'description': updated.description,
    });
    batch.set(
      board,
      {
        'recent':
            b.recent.map((r) => r.id == updated.id ? RecentEntry(r.id, updated.name).toMap() : r.toMap()).toList(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> deleteItem(int id) async {
    final itemRef = items.doc('$id');
    final claimRef = claims.doc('$id');
    final batch = db.batch()
      ..delete(itemRef)
      ..delete(claimRef);
    await batch.commit();
  }

  Future<void> approveClaim(Claim claim) async {
    final itemRef = items.doc('${claim.itemId}');
    final claimRef = claims.doc('${claim.itemId}');
    final itemSnap = await itemRef.get();
    if (!itemSnap.exists) throw AppException('Item is no longer active.');
    final historyRef = history.doc();
    final item = FoundItem.fromMap(itemSnap.data()!);
    final itemMap = item.toMap()..remove('pending');
    final batch = db.batch();
    batch.set(historyRef, {
      'item': itemMap,
      'student': claim.name,
      'studentId': claim.studentId,
      'contact': claim.contact,
      'date': FieldValue.serverTimestamp(),
    });
    batch.delete(itemRef);
    batch.delete(claimRef);
    batch.set(board, {'handovers': FieldValue.increment(1)}, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> rejectClaim(Claim claim) async {
    final itemRef = items.doc('${claim.itemId}');
    final claimRef = claims.doc('${claim.itemId}');
    final itemExists = (await itemRef.get()).exists;
    final batch = db.batch()..delete(claimRef);
    if (itemExists) batch.update(itemRef, {'pending': false});
    await batch.commit();
  }

  Future<void> updateLostReport(
    String id, {
    required ReportStatus status,
    String? adminNote,
    int? matchedItemId,
    bool clearMatch = false,
  }) async {
    final ref = lostReports.doc(id);
    await ref.update({
      'status': status.name,
      if (adminNote != null) 'adminNote': adminNote,
      if (matchedItemId != null) 'matchedItemId': matchedItemId,
      if (clearMatch) 'matchedItemId': null,
    });
  }

  Future<void> deleteLostReport(String id) async {
    final ref = lostReports.doc(id);
    await ref.delete();
  }

  // ------------------------------------------------------------ demo data

  static const List<FoundItem> seedItems = [
    FoundItem(
        id: 101,
        name: 'Black Wallet',
        category: 'Bags',
        location: 'Library',
        date: '2026-12-08',
        description: 'Small black wallet'),
    FoundItem(
        id: 102,
        name: 'University ID Card',
        category: 'Documents',
        location: 'Cafeteria',
        date: '2026-12-09',
        description: 'Student identity card'),
    FoundItem(
        id: 103,
        name: 'USB Drive',
        category: 'Electronics',
        location: 'CS Department',
        date: '2026-12-09',
        description: 'Silver 32GB USB drive'),
    FoundItem(
        id: 104,
        name: 'Water Bottle',
        category: 'Other',
        location: 'Sports Ground',
        date: '2026-12-10',
        description: 'Blue reusable bottle'),
    FoundItem(
        id: 105,
        name: 'House Keys',
        category: 'Other',
        location: 'Hostel',
        date: '2026-12-11',
        description: 'Two keys on a ring'),
  ];

  /// Seeds the database the first time an administrator signs in.
  Future<void> ensureSeeded() async {
    final b = await board.get();
    if (b.exists) return;
    final any = await items.limit(1).get();
    if (any.docs.isNotEmpty) {
      await board.set({'nextItemId': 106, 'handovers': 0, 'recent': []});
      return;
    }
    await _writeSeed();
  }

  /// Deletes every item, claim, handover and lost report, then re-seeds.
  Future<void> resetDemo() async {
    for (final col in [items, claims, history, lostReports]) {
      final snap = await col.get();
      for (var i = 0; i < snap.docs.length; i += 400) {
        final batch = db.batch();
        for (final d in snap.docs.skip(i).take(400)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _writeSeed();
  }

  Future<void> _writeSeed() async {
    final batch = db.batch();
    for (final item in seedItems) {
      batch.set(items.doc('${item.id}'), {...item.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    }
    batch.set(board, {
      'nextItemId': 106,
      'handovers': 0,
      'recent': seedItems.map((x) => RecentEntry(x.id, x.name).toMap()).toList(),
    });
    await batch.commit();
  }

  /// Finds found-item records that may match a lost-item report.
  static List<FoundItem> possibleMatches(
    List<FoundItem> found, {
    required String name,
    required String category,
    required String location,
    String description = '',
    int limit = 4,
  }) {
    final words = '$name $description'.toLowerCase().split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 2).toSet();
    final scored = <(FoundItem, int)>[];
    for (final item in found) {
      var score = 0;
      if (item.category == category) score += 2;
      if (item.location == location) score += 1;
      final hay = '${item.name} ${item.description}'.toLowerCase();
      for (final w in words) {
        if (hay.contains(w)) score += 3;
      }
      if (score >= 3) scored.add((item, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.take(limit).map((e) => e.$1).toList();
  }
}
