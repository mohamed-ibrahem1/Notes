import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/note.dart';

/// Remote data source for notes using Firebase Firestore.
///
/// Responsible for all remote database operations.
class NotesRemoteDataSource {
  final FirebaseFirestore _firestore;

  NotesRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get notes with pagination
  Future<List<Note>> getNotes({
    required int limit,
    DocumentSnapshot? startAfter,
  }) async {
    Query query = _firestore
        .collection('notes')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get().timeout(
      const Duration(seconds: 10),
      onTimeout: () => throw Exception('Loading notes timed out'),
    );

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Note(
        id: doc.id,
        title: data['title'] ?? '',
        content: data['content'] ?? '',
        category: data['category'],
        timestamp: data['timestamp'] as Timestamp,
      );
    }).toList();
  }

  /// Add a new note
  Future<void> addNote({
    required String id,
    required String title,
    required String content,
    String? category,
    required DateTime timestamp,
  }) async {
    await _firestore.collection('notes').doc(id).set({
      'title': title,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'category': category,
    });
  }

  /// Update an existing note
  Future<void> updateNote({
    required String id,
    required String title,
    required String content,
    String? category,
    required DateTime timestamp,
  }) async {
    await _firestore.collection('notes').doc(id).update({
      'title': title,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'category': category,
    });
  }

  /// Delete a note
  Future<void> deleteNote(String id) async {
    await _firestore.collection('notes').doc(id).delete();
  }

  /// Delete multiple notes (batch operation)
  Future<void> deleteNotesByCategory(List<String> ids) async {
    final batch = _firestore.batch();

    for (final id in ids) {
      batch.delete(_firestore.collection('notes').doc(id));
    }

    await batch.commit();
  }

  /// Watch notes in real-time
  Stream<List<Note>> watchNotes() {
    return _firestore
        .collection('notes')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return Note(
              id: doc.id,
              title: data['title'] ?? '',
              content: data['content'] ?? '',
              category: data['category'],
              timestamp: data['timestamp'] as Timestamp,
            );
          }).toList();
        });
  }
}
