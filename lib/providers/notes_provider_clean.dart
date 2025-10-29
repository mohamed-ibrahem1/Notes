import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/services/connectivity_service.dart';
import '../data/repositories/notes_repository.dart';
import '../models/note.dart';

/// Provider that manages notes state for the UI.
///
/// Follows MVVM pattern - this is the ViewModel.
/// Responsible only for state management and UI logic.
class NotesProvider extends ChangeNotifier {
  final NotesRepository _repository;
  final ConnectivityService _connectivityService;

  List<Note> _notes = [];
  bool _isLoading = false;
  bool _hasMoreNotes = true;
  DocumentSnapshot? _lastDocument;
  List<Note> _searchResults = [];
  String _searchQuery = '';

  // Pagination
  static const int _pageSize = 20;

  // Real-time subscription
  StreamSubscription<List<Note>>? _notesStreamSubscription;
  StreamSubscription<bool>? _connectivitySubscription;

  NotesProvider({
    required NotesRepository repository,
    required ConnectivityService connectivityService,
  }) : _repository = repository,
       _connectivityService = connectivityService {
    _initialize();
  }

  // Getters
  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _isLoading;
  bool get isOnline => _connectivityService.isOnline;
  bool get hasMoreNotes => _hasMoreNotes;
  List<Note> get searchResults => _searchResults;
  String get searchQuery => _searchQuery;
  bool get isSearching => _searchQuery.isNotEmpty;

  /// Initialize the provider
  Future<void> _initialize() async {
    // Listen to connectivity changes
    _connectivitySubscription = _connectivityService.connectivityStream.listen((
      isOnline,
    ) {
      if (isOnline) {
        // Just came online, sync unsynced notes
        _syncWithRemote();
        // Enable real-time sync
        _enableRealtimeSync();
      } else {
        // Went offline, cancel stream
        _notesStreamSubscription?.cancel();
      }
      notifyListeners();
    });

    // Enable real-time sync if online
    if (_connectivityService.isOnline) {
      _enableRealtimeSync();
    }
  }

  /// Enable real-time sync with remote source
  void _enableRealtimeSync() {
    if (!_connectivityService.isOnline) return;

    _notesStreamSubscription?.cancel();

    _notesStreamSubscription = _repository.watchNotes().listen(
      (notes) {
        _notes = notes;
        notifyListeners();

        if (kDebugMode) {
          print('Real-time sync: ${notes.length} notes updated');
        }
      },
      onError: (error) {
        if (kDebugMode) print('Real-time sync error: $error');
      },
    );

    if (kDebugMode) print('Real-time sync enabled for notes');
  }

  /// Load notes (from cache or remote)
  Future<void> loadNotes({bool refresh = false}) async {
    if (_isLoading) return;

    if (refresh && _connectivityService.isOnline) {
      _lastDocument = null;
      _hasMoreNotes = true;
    }

    _setLoading(true);

    try {
      if (_connectivityService.isOnline && refresh) {
        // Load from remote with pagination
        final remoteNotes = await _repository.loadNotesFromRemote(
          pageSize: _pageSize,
          lastDocument: _lastDocument,
        );

        _hasMoreNotes = remoteNotes.length == _pageSize;

        // Get last document for next page (if needed)
        // This is a simplification - in production, you'd need to handle this better
      }

      // Always load from cache
      _notes = await _repository.getNotesFromCache();

      if (kDebugMode) {
        print('✅ Notes: Loaded ${_notes.length} notes');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error loading notes: $e');
      _notes = [];
    } finally {
      _setLoading(false);
    }
  }

  /// Load more notes (pagination)
  Future<void> loadMoreNotes() async {
    if (!_hasMoreNotes || _isLoading || !_connectivityService.isOnline) return;
    await loadNotes();
  }

  /// Add a new note
  Future<void> addNote(String title, String content, {String? category}) async {
    try {
      await _repository.addNote(
        title: title,
        content: content,
        category: category,
        isOnline: _connectivityService.isOnline,
      );

      // Reload from cache
      await loadNotes();

      if (kDebugMode) {
        print('✅ Notes: Note added successfully');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error adding note: $e');
      rethrow;
    }
  }

  /// Update a note
  Future<void> updateNote(
    String id,
    String title,
    String content, {
    String? category,
  }) async {
    try {
      await _repository.updateNote(
        id: id,
        title: title,
        content: content,
        category: category,
        isOnline: _connectivityService.isOnline,
      );

      await loadNotes();

      if (kDebugMode) print('✅ Notes: Note updated successfully');
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error updating note: $e');
      rethrow;
    }
  }

  /// Delete a note
  Future<void> deleteNote(String id) async {
    try {
      await _repository.deleteNote(
        id: id,
        isOnline: _connectivityService.isOnline,
      );

      await loadNotes();

      if (kDebugMode) print('✅ Notes: Note deleted successfully');
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error deleting note: $e');
      rethrow;
    }
  }

  /// Delete category and all its notes
  Future<void> deleteCategoryAndNotes(String category) async {
    try {
      await _repository.deleteCategoryAndNotes(
        category: category,
        isOnline: _connectivityService.isOnline,
      );

      await loadNotes();

      if (kDebugMode) {
        print('✅ Notes: Category "$category" deleted successfully');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error deleting category: $e');
      rethrow;
    }
  }

  /// Clear all notes
  Future<void> clearAllNotes() async {
    try {
      await _repository.clearAllNotes(isOnline: _connectivityService.isOnline);

      await loadNotes();

      if (kDebugMode) print('✅ Notes: All notes cleared');
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error clearing notes: $e');
      rethrow;
    }
  }

  /// Search notes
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

  /// Clear search
  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    notifyListeners();
  }

  /// Get notes by category
  List<Note> getNotesByCategory(String category) {
    return _notes.where((note) => note.category == category).toList();
  }

  /// Get all categories
  Future<List<String>> get categories async {
    return await _repository.getCategories();
  }

  /// Sync unsynced notes with remote
  Future<void> _syncWithRemote() async {
    if (!_connectivityService.isOnline) return;

    try {
      await _repository.syncUnsyncedNotes();
      await loadNotes(refresh: true);

      if (kDebugMode) print('✅ Notes: Sync completed');
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error syncing: $e');
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _notesStreamSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
