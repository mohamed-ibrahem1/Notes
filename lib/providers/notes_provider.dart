import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/note.dart';

class NotesProvider extends ChangeNotifier {
  List<Note> _notes = [];
  bool _isLoading = false;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _isLoading;
  List<Note> _searchResults = [];
  String _searchQuery = '';

  // Get notes by category
  List<Note> getNotesByCategory(String category) {
    return _notes.where((note) => note.category == category).toList();
  }

  List<Note> get searchResults => _searchResults;
  String get searchQuery => _searchQuery;
  bool get isSearching => _searchQuery.isNotEmpty;
  // Get all categories
  List<String> get categories {
    final categorySet = <String>{};
    for (final note in _notes) {
      if (note.category != null && note.category!.isNotEmpty) {
        categorySet.add(note.category!);
      }
    }
    return categorySet.toList()..sort();
  }

  // Add search method
  void searchNotes(String query) {
    _searchQuery = query.toLowerCase().trim();

    if (_searchQuery.isEmpty) {
      _searchResults = [];
    } else {
      _searchResults = _notes.where((note) {
        return note.title.toLowerCase().contains(_searchQuery) ||
            note.content.toLowerCase().contains(_searchQuery) ||
            (note.category?.toLowerCase().contains(_searchQuery) ?? false);
      }).toList();
    }

    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    notifyListeners();
  }

  Future<void> loadNotes() async {
    _setLoading(true);
    try {
      final querySnapshot = await _firestore
          .collection('notes')
          .orderBy('timestamp', descending: true)
          .get();

      _notes = querySnapshot.docs
          .map((doc) => Note.fromMap(doc.data(), doc.id))
          .toList();

      if (kDebugMode) print('Loaded ${_notes.length} notes');
    } catch (e) {
      if (kDebugMode) print('Error loading notes: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addNote(String title, String content, {String? category}) async {
    try {
      final docRef = await _firestore.collection('notes').add({
        'title': title,
        'content': content,
        'timestamp': Timestamp.now(),
        'category': category,
      });

      final newNote = Note(
        id: docRef.id,
        title: title,
        content: content,
        timestamp: Timestamp.now(),
        category: category,
      );

      _notes.insert(0, newNote);
      notifyListeners();

      if (kDebugMode) print('Note added successfully');
    } catch (e) {
      if (kDebugMode) print('Error adding note: $e');
      rethrow;
    }
  }

  Future<void> deleteCategoryAndNotes(String category) async {
    try {
      // Get all notes in this category
      final notesToDelete = _notes
          .where((note) => note.category == category)
          .toList();

      // Delete from Firestore
      final batch = _firestore.batch();
      for (final note in notesToDelete) {
        batch.delete(_firestore.collection('notes').doc(note.id));
      }
      await batch.commit();

      // Remove from local list
      _notes.removeWhere((note) => note.category == category);
      notifyListeners();

      if (kDebugMode)
        print('Category "$category" and its notes deleted successfully');
    } catch (e) {
      if (kDebugMode) print('Error deleting category: $e');
      rethrow;
    }
  }

  Future<void> updateNote(
    String id,
    String title,
    String content, {
    String? category,
  }) async {
    try {
      await _firestore.collection('notes').doc(id).update({
        'title': title,
        'content': content,
        'timestamp': Timestamp.now(),
        'category': category,
      });

      final index = _notes.indexWhere((note) => note.id == id);
      if (index != -1) {
        _notes[index] = _notes[index].copyWith(
          title: title,
          content: content,
          timestamp: Timestamp.now(),
          category: category,
        );
        notifyListeners();
      }

      if (kDebugMode) print('Note updated successfully');
    } catch (e) {
      if (kDebugMode) print('Error updating note: $e');
      rethrow;
    }
  }

  Future<void> deleteNote(String id) async {
    try {
      await _firestore.collection('notes').doc(id).delete();

      _notes.removeWhere((note) => note.id == id);
      notifyListeners();

      if (kDebugMode) print('Note deleted successfully');
    } catch (e) {
      if (kDebugMode) print('Error deleting note: $e');
      rethrow;
    }
  }

  Future<void> clearAllNotes() async {
    try {
      final batch = _firestore.batch();
      for (final note in _notes) {
        batch.delete(_firestore.collection('notes').doc(note.id));
      }
      await batch.commit();

      _notes.clear();
      notifyListeners();

      if (kDebugMode) print('All notes cleared successfully');
    } catch (e) {
      if (kDebugMode) print('Error clearing notes: $e');
      rethrow;
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }
}
