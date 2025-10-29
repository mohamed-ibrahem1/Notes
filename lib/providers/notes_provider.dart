import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/note.dart';
import '../models/note_local.dart';

class NotesProvider extends ChangeNotifier {
  List<Note> _notes = [];
  bool _isLoading = false;
  bool _isOnline = true;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Box<NoteLocal>? _notesBox;

  // Pagination
  static const int _pageSize = 20;
  DocumentSnapshot? _lastDocument;
  bool _hasMoreNotes = true;

  // Real-time stream subscription
  StreamSubscription<QuerySnapshot>? _notesStreamSubscription;

  List<Note> get notes => List.unmodifiable(_notes);
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;
  bool get hasMoreNotes => _hasMoreNotes;
  bool get isInitialized => _notesBox != null;
  List<Note> _searchResults = [];
  String _searchQuery = '';

  // Initialize Hive and connectivity monitoring
  Future<void> initializeLocal() async {
    try {
      // Open Hive box
      _notesBox = await Hive.openBox<NoteLocal>('notes');

      // Check initial connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);

      // Monitor connectivity changes
      Connectivity().onConnectivityChanged.listen((
        List<ConnectivityResult> results,
      ) {
        final wasOnline = _isOnline;
        _isOnline = !results.contains(ConnectivityResult.none);

        if (_isOnline && !wasOnline) {
          // Just came online, sync with Firestore
          if (kDebugMode) print('Came online, syncing with Firestore...');
          _syncWithFirestore();
          // Enable real-time sync
          enableRealtimeSync();
        } else if (!_isOnline && wasOnline) {
          // Went offline, cancel stream
          _notesStreamSubscription?.cancel();
        }
        notifyListeners();
      });

      // Enable real-time sync if online
      if (_isOnline) {
        enableRealtimeSync();
      }

      if (kDebugMode) print('Hive initialized, isOnline: $_isOnline');
    } catch (e) {
      if (kDebugMode) print('Error initializing Hive: $e');
    }
  }

  // Enable real-time sync with Firestore using snapshots
  void enableRealtimeSync() {
    if (!_isOnline || _notesBox == null) return;

    _notesStreamSubscription?.cancel();

    _notesStreamSubscription = _firestore
        .collection('notes')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
          (snapshot) async {
            if (_notesBox == null) return;

            try {
              // Process document changes incrementally
              for (var change in snapshot.docChanges) {
                final data = change.doc.data();
                if (data == null) continue;

                final timestamp = (data['timestamp'] as Timestamp).toDate();

                switch (change.type) {
                  case DocumentChangeType.added:
                  case DocumentChangeType.modified:
                    // Update or add to local cache
                    await _notesBox!.put(
                      change.doc.id,
                      NoteLocal(
                        id: change.doc.id,
                        title: data['title'] ?? '',
                        content: data['content'] ?? '',
                        category: data['category'],
                        timestamp: timestamp,
                        isSynced: true,
                      ),
                    );
                    break;
                  case DocumentChangeType.removed:
                    // Remove from local cache
                    await _notesBox!.delete(change.doc.id);
                    break;
                }
              }

              // Reload from local cache
              _notes =
                  _notesBox!.values
                      .map(
                        (local) => Note(
                          id: local.id,
                          title: local.title,
                          content: local.content,
                          category: local.category,
                          timestamp: Timestamp.fromDate(local.timestamp),
                        ),
                      )
                      .toList()
                    ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

              notifyListeners();

              if (kDebugMode) {
                print(
                  'Real-time sync: ${snapshot.docChanges.length} changes processed',
                );
              }
            } catch (e) {
              if (kDebugMode) print('Error processing real-time changes: $e');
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
    super.dispose();
  }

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

  Future<void> loadNotes({bool refresh = false}) async {
    // Return early if not initialized
    if (_notesBox == null) {
      if (kDebugMode) print('⚠️ Notes: Box not initialized yet, skipping load');
      _setLoading(false);
      return;
    }

    if (kDebugMode) {
      print(
        '📖 Notes loadNotes() called: refresh=$refresh, isOnline=$_isOnline',
      );
      print('📖 Notes: Current cache has ${_notesBox!.length} items');
      print('📖 Notes: Current _notes list has ${_notes.length} items');
    }

    // Prevent concurrent loads
    if (_isLoading) return;

    // If refreshing and online, reset pagination (but DON'T clear local cache)
    if (refresh && _isOnline) {
      if (kDebugMode) print('📖 Notes: Resetting pagination (online refresh)');
      _lastDocument = null;
      _hasMoreNotes = true;
    }

    _setLoading(true);

    try {
      if (_isOnline) {
        // Try to load from Firestore with pagination
        try {
          Query query = _firestore
              .collection('notes')
              .orderBy('timestamp', descending: true)
              .limit(_pageSize);

          // If not first page, start after last document
          if (_lastDocument != null && !refresh) {
            query = query.startAfterDocument(_lastDocument!);
          }

          final QuerySnapshot querySnapshot = await query.get().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Loading notes timed out'),
          );

          // Check if we have more notes
          _hasMoreNotes = querySnapshot.docs.length == _pageSize;

          // Update last document for next page
          if (querySnapshot.docs.isNotEmpty) {
            _lastDocument = querySnapshot.docs.last;
          }

          // Update local cache with Firestore data (batch operation)
          final batch = <String, NoteLocal>{};
          for (var doc in querySnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final timestamp = (data['timestamp'] as Timestamp).toDate();

            batch[doc.id] = NoteLocal(
              id: doc.id,
              title: data['title'] ?? '',
              content: data['content'] ?? '',
              category: data['category'],
              timestamp: timestamp,
              isSynced: true,
            );
          }

          // Write all at once for better performance
          await _notesBox!.putAll(batch);

          if (kDebugMode) {
            print(
              '📥 Notes: Loaded ${querySnapshot.docs.length} notes from Firestore',
            );
          }
        } catch (e) {
          if (kDebugMode) {
            print(
              '⚠️ Notes: Error loading from Firestore: $e, using local cache',
            );
          }
        }
      } else {
        if (kDebugMode) {
          print('📴 Notes: Offline mode - loading from local cache only');
          print('📴 Notes: Cache has ${_notesBox!.length} items before load');
        }
      }

      // Always load from local cache (this ensures offline mode works)
      final cacheNotes = _notesBox!.values.toList();
      if (kDebugMode) {
        print('✅ Notes: Loading ${cacheNotes.length} notes from cache');
      }

      _notes =
          cacheNotes
              .map(
                (local) => Note(
                  id: local.id,
                  title: local.title,
                  content: local.content,
                  category: local.category,
                  timestamp: Timestamp.fromDate(local.timestamp),
                ),
              )
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      if (kDebugMode) {
        print('✅ Notes: Loaded ${_notes.length} notes from local cache');
        print('📊 Notes: Online: $_isOnline, Has more: $_hasMoreNotes');
        if (_notes.isNotEmpty) {
          print('📊 Notes: First note title: "${_notes.first.title}"');
          print('📊 Notes: Last note title: "${_notes.last.title}"');
        }
      }
      _setLoading(false);
    } catch (e) {
      if (kDebugMode) print('❌ Notes: Error loading notes: $e');
      _notes = [];
      _setLoading(false);
    }
  }

  // Load more notes (pagination)
  Future<void> loadMoreNotes() async {
    if (!_hasMoreNotes || _isLoading) return;

    await loadNotes();
  }

  Future<void> addNote(String title, String content, {String? category}) async {
    if (_notesBox == null) {
      if (kDebugMode) print('⚠️ Notes: Cannot add note, box not initialized');
      return;
    }

    try {
      final timestamp = DateTime.now();
      final id = DateTime.now().millisecondsSinceEpoch.toString();

      if (kDebugMode) {
        print('➕ Notes: Adding new note with ID: $id');
        print('➕ Notes: Title: "$title"');
        print('➕ Notes: isOnline: $_isOnline');
      }

      // Save locally immediately
      final localNote = NoteLocal(
        id: id,
        title: title,
        content: content,
        category: category,
        timestamp: timestamp,
        isSynced: false,
      );
      await _notesBox!.put(id, localNote);

      if (kDebugMode) {
        print('✅ Notes: Saved to local cache');
        print('✅ Notes: Cache now has ${_notesBox!.length} items');
      }

      // Try to sync to Firestore if online
      if (_isOnline) {
        try {
          await _firestore.collection('notes').doc(id).set({
            'title': title,
            'content': content,
            'timestamp': Timestamp.fromDate(timestamp),
            'category': category,
          });

          // Mark as synced
          localNote.isSynced = true;
          await localNote.save();

          if (kDebugMode) print('✅ Notes: Synced to Firestore successfully');
        } catch (e) {
          if (kDebugMode) print('⚠️ Notes: Added locally, will sync later: $e');
        }
      } else {
        if (kDebugMode) print('📴 Notes: Added locally (offline)');
      }

      // Reload notes from local cache
      await loadNotes();

      if (kDebugMode) {
        print('✅ Notes: Note list reloaded, total notes: ${_notes.length}');
      }
    } catch (e) {
      if (kDebugMode) print('Error adding note: $e');
      rethrow;
    }
  }

  Future<void> deleteCategoryAndNotes(String category) async {
    if (_notesBox == null) return;

    try {
      // Get all notes in this category
      final notesToDelete = _notesBox!.values
          .where((note) => note.category == category)
          .toList();

      // Delete locally
      for (final note in notesToDelete) {
        await _notesBox!.delete(note.id);
      }

      // Try to delete from Firestore if online
      if (_isOnline) {
        try {
          final batch = _firestore.batch();
          for (final note in notesToDelete) {
            batch.delete(_firestore.collection('notes').doc(note.id));
          }
          await batch.commit();
          if (kDebugMode) print('Category "$category" deleted from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Category deleted locally, Firestore delete failed: $e');
        }
      }

      // Reload notes
      await loadNotes();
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
    if (_notesBox == null) return;

    try {
      final timestamp = DateTime.now();
      final localNote = _notesBox!.get(id);

      if (localNote != null) {
        // Update locally
        localNote.title = title;
        localNote.content = content;
        localNote.category = category;
        localNote.timestamp = timestamp;
        localNote.isSynced = false;
        await localNote.save();

        // Try to sync to Firestore if online
        if (_isOnline) {
          try {
            await _firestore.collection('notes').doc(id).update({
              'title': title,
              'content': content,
              'timestamp': Timestamp.fromDate(timestamp),
              'category': category,
            });

            localNote.isSynced = true;
            await localNote.save();

            if (kDebugMode) print('Note updated and synced');
          } catch (e) {
            if (kDebugMode) print('Note updated locally, will sync later: $e');
          }
        } else {
          if (kDebugMode) print('Note updated locally (offline)');
        }

        // Reload notes
        await loadNotes();
      }
    } catch (e) {
      if (kDebugMode) print('Error updating note: $e');
      rethrow;
    }
  }

  Future<void> deleteNote(String id) async {
    if (_notesBox == null) return;

    try {
      // Delete locally
      await _notesBox!.delete(id);

      // Try to delete from Firestore if online
      if (_isOnline) {
        try {
          await _firestore.collection('notes').doc(id).delete();
          if (kDebugMode) print('Note deleted from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Note deleted locally, Firestore delete failed: $e');
        }
      } else {
        if (kDebugMode) print('Note deleted locally (offline)');
      }

      // Reload notes
      await loadNotes();
    } catch (e) {
      if (kDebugMode) print('Error deleting note: $e');
      rethrow;
    }
  }

  Future<void> clearAllNotes() async {
    if (_notesBox == null) return;

    try {
      // Clear locally
      await _notesBox!.clear();

      // Try to clear from Firestore if online
      if (_isOnline) {
        try {
          final batch = _firestore.batch();
          for (final note in _notes) {
            batch.delete(_firestore.collection('notes').doc(note.id));
          }
          await batch.commit();
          if (kDebugMode) print('All notes cleared from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Notes cleared locally, Firestore clear failed: $e');
        }
      }

      // Reload notes
      await loadNotes();
    } catch (e) {
      if (kDebugMode) print('Error clearing notes: $e');
      rethrow;
    }
  }

  // Sync unsynced local notes to Firestore
  Future<void> _syncWithFirestore() async {
    if (!_isOnline || _notesBox == null) return;

    try {
      // Sync unsynced notes
      final unsyncedNotes = _notesBox!.values
          .where((n) => !n.isSynced)
          .toList();

      if (unsyncedNotes.isEmpty) {
        if (kDebugMode) print('No notes to sync');
        return;
      }

      if (kDebugMode)
        print('Syncing ${unsyncedNotes.length} notes to Firestore...');

      // Batch operations for better performance
      final batch = _firestore.batch();

      for (var note in unsyncedNotes) {
        try {
          final docRef = _firestore.collection('notes').doc(note.id);
          batch.set(docRef, {
            'title': note.title,
            'content': note.content,
            'timestamp': Timestamp.fromDate(note.timestamp),
            'category': note.category,
          });

          note.isSynced = true;
          await note.save();

          if (kDebugMode) print('Prepared note for sync: ${note.id}');
        } catch (e) {
          if (kDebugMode) print('Failed to prepare note ${note.id}: $e');
        }
      }

      // Commit batch operation
      await batch.commit();

      if (kDebugMode)
        print('Sync completed - ${unsyncedNotes.length} notes synced');
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error syncing with Firestore: $e');
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }
}
