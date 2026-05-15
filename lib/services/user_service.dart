import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final CollectionReference _users = _db.collection('users');

  static Future<int> getScanCredits(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return 0;
    final data = doc.data() as Map<String, dynamic>?;
    return (data?['scan_credits'] as int?) ?? 0;
  }

  static Future<void> initUserIfNew(String uid) async {
    final docRef = _users.doc(uid);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      await docRef.set({'scan_credits': 3});
    }
  }

  static Future<void> deductScanCredit(String uid) async {
    final docRef = _users.doc(uid);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      int current = 0;
      if (snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        current = (data?['scan_credits'] as int?) ?? 0;
      }
      final newVal = (current > 0) ? current - 1 : 0;
      tx.set(docRef, {'scan_credits': newVal}, SetOptions(merge: true));
    });
  }

  static Future<void> addScanCredits(String uid, int amount) async {
    final docRef = _users.doc(uid);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      int current = 0;
      if (snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        current = (data?['scan_credits'] as int?) ?? 0;
      }
      tx.set(docRef, {'scan_credits': current + amount}, SetOptions(merge: true));
    });
  }
}
