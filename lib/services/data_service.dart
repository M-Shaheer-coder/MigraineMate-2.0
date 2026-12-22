import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get the currently logged-in user's ID.
  String get uid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return user.uid;
  }

  // Access a collection belonging to the current user.
  CollectionReference<Map<String, dynamic>> _collection(
    String name,
  ) {
    return _db.collection('users').doc(uid).collection(name);
  }

  // Retrieve records in newest-first order.
  Stream<QuerySnapshot<Map<String, dynamic>>> watch(
    String name,
  ) {
    return _collection(name).orderBy('createdAt', descending: true).snapshots();
  }

  // Add a new record.
  Future<void> add(
    String name,
    Map<String, dynamic> data,
  ) async {
    await _collection(name).add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update an existing record.
  Future<void> update(
    String name,
    String id,
    Map<String, dynamic> data,
  ) async {
    await _collection(name).doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete an existing record.
  Future<void> delete(
    String name,
    String id,
  ) async {
    await _collection(name).doc(id).delete();
  }

  // Retrieve the user's profile.
  Future<Map<String, dynamic>?> getProfile() async {
    final snapshot = await _db.collection('users').doc(uid).get();

    return snapshot.data();
  }

  // Create or update the user's profile.
  Future<void> updateProfile(
    Map<String, dynamic> data,
  ) async {
    await _db.collection('users').doc(uid).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
