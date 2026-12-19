import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/opportunity.dart';
import '../services/firestore_query_service.dart';

class OpportunityRepository {
  OpportunityRepository(this._db);
  final FirebaseFirestore _db;

  Stream<List<Opportunity>> watchPublished({String? search, String? type}) {
    Query<Map<String, dynamic>> query = _db
        .collection('opportunities')
        .where('status', isEqualTo: 'published')
        .orderBy('createdAt', descending: true)
        .limit(50);
    if (type != null && type.isNotEmpty) {
      query = _db
          .collection('opportunities')
          .where('status', isEqualTo: 'published')
          .where('type', isEqualTo: type)
          .orderBy('createdAt', descending: true)
          .limit(50);
    }
    final fallback = _db
        .collection('opportunities')
        .where('status', isEqualTo: 'published')
        .limit(200);
    return watchWithIndexFallback(primary: query, fallback: fallback)
        .map((snapshot) {
      final items = snapshot.docs
          .map((doc) => Opportunity.fromMap(doc.id, doc.data()))
          .toList();
      final term = search?.trim().toLowerCase() ?? '';
      final filtered = items
          .where((item) =>
              (type == null || type.isEmpty || item.type == type) &&
              (term.isEmpty ||
                  item.title.toLowerCase().contains(term) ||
                  item.companyName.toLowerCase().contains(term) ||
                  item.location.toLowerCase().contains(term)))
          .toList()
        ..sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
      return filtered;
    });
  }

  Stream<List<Opportunity>> watchOwned(String uid) => watchWithIndexFallback(
        primary: _db
            .collection('opportunities')
            .where('ownerId', isEqualTo: uid)
            .orderBy('createdAt', descending: true)
            .limit(50),
        fallback: _db
            .collection('opportunities')
            .where('ownerId', isEqualTo: uid)
            .limit(200),
      ).map((snapshot) => snapshot.docs
          .map((doc) => Opportunity.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))));

  Future<void> save(String uid, String opportunityId) => _db
          .collection('users')
          .doc(uid)
          .collection('saved')
          .doc(opportunityId)
          .set(
        {
          'opportunityId': opportunityId,
          'savedAt': FieldValue.serverTimestamp()
        },
      );

  Future<void> apply(String uid, Opportunity opportunity) async {
    final ref = _db.collection('applications').doc('${opportunity.id}_$uid');
    await ref.set({
      'opportunityId': opportunity.id,
      'applicantId': uid,
      'ownerId': opportunity.ownerId,
      'status': 'submitted',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> create(Map<String, dynamic> data) async {
    await _db.collection('opportunities').add({
      ...data,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
