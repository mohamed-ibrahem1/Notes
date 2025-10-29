import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/connectivity_service.dart';
import '../../data/data_sources/local/notes_local_data_source.dart';
import '../../data/repositories/notes_repository.dart';
import '../../models/note.dart';

/// ViewModel for managing notes presentation logic and UI state.
///
/// Follows MVVM pattern - contains UI state and presentation logic only.
/// All business logic is delegated to NotesRepository.
class NotesViewModel extends ChangeNotifier {
  final NotesRepository _repository;
  final NotesLocalDataSource _localDataSource;
  final ConnectivityService _connectivityService;

  // UI State
  List<Note> _notes = [];
  bool _isLoading = false;
  bool _hasMoreNotes = true;
  List<Note> _searchResults = [];
  String _searchQuery = '';

  // Real-time stream subscription
  StreamSubscription<List<Note>>? _notesStreamSubscription;
  StreamSubscription<bool>? _connectivitySubscription;

  NotesViewModel({
    required NotesRepository repository,
    required NotesLocalDataSource localDataSource,
    required ConnectivityService connectivityService,
  }) : _repository = repository,
       _localDataSource = localDataSource,
       _connectivityService = connectivityService;

  // Getters - UI State
  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _isLoading;
  bool get isOnline => _connectivityService.isOnline;
  bool get hasMoreNotes => _hasMoreNotes;
  bool get isInitialized => _localDataSource.isInitialized;
  List<Note> get searchResults => _searchResults;
  String get searchQuery => _searchQuery;
  bool get isSearching => _searchQuery.isNotEmpty;

  /// Initialize the view model
  Future<void> initialize() async {
    // Initialize local data source
    await _localDataSource.initialize();

    // Monitor connectivity changes
    _connectivitySubscription = _connectivityService.connectivityStream.listen((
      isNowOnline,
    ) {
      final wasOnline = _connectivityService.isOnline;

      if (isNowOnline && !wasOnline) {
        // Just came online, sync with Firestore
        if (kDebugMode) print('Came online, syncing with Firestore...');
        _syncWithFirestore();
        enableRealtimeSync();
      } else if (!isNowOnline && wasOnline) {
        // Went offline, cancel stream
        _notesStreamSubscription?.cancel();
      }
      notifyListeners();
    });

    // Enable real-time sync if online
    if (isOnline) {
      enableRealtimeSync();
    }

    if (kDebugMode) print('NotesViewModel initialized, isOnline: $isOnline');
  }

  /// Enable real-time sync with Firestore
  void enableRealtimeSync() {
    if (!isOnline || !_localDataSource.isInitialized) return;

    _notesStreamSubscription?.cancel();

    _notesStreamSubscription = _repository.watchNotes().listen(
      (remoteNotes) async {
        // Update local cache through repository
        _notes = remoteNotes;
        notifyListeners();

        if (kDebugMode) {
          print('Real-time sync: ${remoteNotes.length} notes received');
        }
      },
      onError: (error) {
        if (kDebugMode) print('Real-time sync error: $error');
      },
    );

    if (kDebugMode) print('Real-time sync enabled for notes');
  }

  @override
  void dispose() {
    _notesStreamSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  /// Command: Load notes from repository
  Future<void> loadNotes({bool refresh = false}) async {
    if (!_localDataSource.isInitialized) {
      if (kDebugMode) print('⚠️ Notes: Not initialized yet, skipping load');
      _setLoading(false);
      return;
    }

    if (_isLoading) return;

    _setLoading(true);

    try {
      if (isOnline) {
        // Load from remote and cache
        final remoteNotes = await _repository.loadNotesFromRemote(
          pageSize: 20,
          lastDocument: null,
        );
        _notes = remoteNotes;
        // Pagination is currently disabled in the UI, so hide the footer spinner
        _hasMoreNotes = false;
      } else {
        // Load from cache only
        _notes = await _repository.getNotesFromCache();
        _hasMoreNotes = false;
      }

      if (kDebugMode) print('✅ Loaded ${_notes.length} notes');
    } catch (e) {
      if (kDebugMode) print('⚠️ Error loading notes: $e');
      // Load from cache on error
      _notes = await _repository.getNotesFromCache();
      _hasMoreNotes = false;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Add a new note
  Future<void> addNote({
    required String title,
    required String content,
    String? category,
  }) async {
    _setLoading(true);

    try {
      await _repository.addNote(
        title: title,
        content: content,
        category: category,
        isOnline: isOnline,
      );

      // Immediately refresh from local cache to reflect change offline/online
      _notes = await _repository.getNotesFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error adding note: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Update an existing note
  Future<void> updateNote({
    required String id,
    required String title,
    required String content,
    String? category,
  }) async {
    _setLoading(true);

    try {
      await _repository.updateNote(
        id: id,
        title: title,
        content: content,
        category: category,
        isOnline: isOnline,
      );

      // Refresh from local cache to reflect change immediately
      _notes = await _repository.getNotesFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error updating note: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Delete a note
  Future<void> deleteNote(String id) async {
    _setLoading(true);

    try {
      await _repository.deleteNote(id: id, isOnline: isOnline);

      // Update UI immediately
      _notes.removeWhere((note) => note.id == id);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error deleting note: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Delete category and all its notes
  Future<void> deleteCategoryAndNotes(String category) async {
    _setLoading(true);

    try {
      await _repository.deleteCategoryAndNotes(
        category: category,
        isOnline: isOnline,
      );

      // Refresh from local cache to reflect change immediately
      _notes = await _repository.getNotesFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error deleting category: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Clear all notes
  Future<void> clearAllNotes() async {
    _setLoading(true);

    try {
      await _repository.clearAllNotes(isOnline: isOnline);

      // Clear UI
      _notes = [];
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error clearing notes: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Search notes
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

  /// Command: Clear search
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
  List<String> get categories {
    final categorySet = <String>{};
    for (final note in _notes) {
      if (note.category != null && note.category!.isNotEmpty) {
        categorySet.add(note.category!);
      }
    }
    return categorySet.toList()..sort();
  }

  // Private helper methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _syncWithFirestore() async {
    try {
      await _repository.syncUnsyncedNotes();
      await loadNotes();
    } catch (e) {
      if (kDebugMode) print('Error syncing with Firestore: $e');
    }
  }
}
