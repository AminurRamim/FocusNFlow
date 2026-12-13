import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../room_discovery_screen.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  String get uid => _auth.currentUser!.uid;

  Stream<User?> authChanges() => _auth.authStateChanges();

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _db.collection('users').doc(cred.user!.uid).set({
      'displayName': displayName,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'courses': <String>[],
      'availability': <Map<String, String>>[],
    });
  }

  Future<void> signOut() => _auth.signOut();

  Stream<List<StudyRoom>> rooms() {
    return _db.collection('rooms').snapshots().map((snap) {
      return snap.docs.map((d) {
        final data = d.data();
        final ts = data['updatedAt'];
        return StudyRoom(
          id: d.id,
          name: data['name'] as String? ?? d.id,
          capacity: (data['capacity'] as num?)?.toInt() ?? 0,
          currentOccupancy: (data['currentOccupancy'] as num?)?.toInt() ?? -1,
          amenities: List<String>.from(data['amenities'] as List? ?? const []),
          updatedAt: ts is Timestamp ? ts.toDate() : null,
        );
      }).toList();
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> myGroups() {
    return _db
        .collection('groups')
        .where('members', arrayContains: uid)
        .snapshots();
  }

  Future<String> createGroup({
    required String name,
    required String course,
    required int capacity,
  }) async {
    final ref = await _db.collection('groups').add({
      'name': name,
      'course': course,
      'owner': uid,
      'members': [uid],
      'capacity': capacity,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> joinGroup(String groupId) async {
    await _functions
        .httpsCallable('joinGroup')
        .call<Map<String, dynamic>>({'groupId': groupId});
  }

  Future<void> leaveGroup(String groupId) async {
    await _functions
        .httpsCallable('leaveGroup')
        .call<Map<String, dynamic>>({'groupId': groupId});
  }

  Future<String> proposeSession({
    required String groupId,
    required String roomId,
    required DateTime start,
    required DateTime end,
  }) async {
    final result = await _functions
        .httpsCallable('proposeSession')
        .call<Map<String, dynamic>>({
      'groupId': groupId,
      'roomId': roomId,
      'start': start.toUtc().toIso8601String(),
      'end': end.toUtc().toIso8601String(),
    });
    return result.data['sessionId'] as String;
  }
}
