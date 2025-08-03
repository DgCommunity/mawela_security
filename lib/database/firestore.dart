import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreDatabase {
  User? user = FirebaseAuth.instance.currentUser;

  final CollectionReference incidents =
      FirebaseFirestore.instance.collection('Incidents');

  final CollectionReference comments =
      FirebaseFirestore.instance.collection('Comments');

  final CollectionReference announcements =
      FirebaseFirestore.instance.collection('Announcements');

  final CollectionReference users =
      FirebaseFirestore.instance.collection('Users');

  final CollectionReference panic =
      FirebaseFirestore.instance.collection('Panic');

  Future<void> addIncident(Map<String, dynamic> incident) {
    return incidents.add(incident);
  }

  Stream<QuerySnapshot> getAnnouncements() {
    final announcementsStream = FirebaseFirestore.instance
        .collection('Announcements')
        .snapshots();
    return announcementsStream;
  }

  Future<void> addComment(String comment, String UID) {
    return FirebaseFirestore.instance
        .collection("Comments")
        .doc(UID)
        .collection("Text")
        .add({
      'UserEmail': user!.email,
      'Comment': comment,
      'incidentID': UID,
      'TimeStamp': Timestamp.now(),
    });
  }

  Stream<int> getTotalReportedIncidents() {
    return incidents.snapshots().map((snapshot) {
      final filteredDocs = snapshot.docs.where((doc) => (doc['removed'] ?? false) == false).toList();
      return filteredDocs.length;
    });
  }

  Stream<QuerySnapshot> getIncidentsStream() {
    final incidentsStream = FirebaseFirestore.instance
        .collection('Incidents')
        .orderBy(
          'date',
          descending: true,
        )
        .snapshots();
    return incidentsStream;
  }

  Future<bool> isUsernameUnique(String username) async {
    final result =
    await users.where('username', isEqualTo: username).get();
    return result.docs.isEmpty;
  }

  Stream<QuerySnapshot> getCommentsStream(String UID) {
    final commentsStream = FirebaseFirestore.instance
        .collection('Comments')
        .doc(UID)
        .collection("Text")
        .orderBy('TimeStamp', descending: false)
        .snapshots();
    return commentsStream;
  }

  Future<void> logPanicEvent({double? latitude, double? longitude}) async {
    await panic.add({
      'userEmail': user?.email ?? 'Unknown',
      'timestamp': Timestamp.now(),
      'latitude': latitude,
      'longitude': longitude,
    });
  }
}
