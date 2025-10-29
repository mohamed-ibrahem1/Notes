import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/note.dart';
import '../../models/note_local.dart';
import '../data_sources/local/notes_local_data_source.dart';
import '../data_sources/remote/notes_remote_data_source.dart';

/// Repository that manages notes data from both local and remote sources.
///
/// This is the single source of truth for notes data.
/// Follows the repository pattern for clean architecture.
class NotesRepository {
  final NotesLocalDataSource _localDataSource;
  final NotesRemoteDataSource _remoteDataSource;

  NotesRepository({
    required NotesLocalDataSource localDataSource,
    required NotesRemoteDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  /// Get all notes from local cache
  Future<List<Note>> getNotesFromCache() async {
    final localNotes = await _localDataSource.getAllNotes();
    return localNotes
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
  }

  /// Load notes from remote source with pagination
  Future<List<Note>> loadNotesFromRemote({
    required int pageSize,
    DocumentSnapshot? lastDocument,
  }) async {
    final remoteNotes = await _remoteDataSource.getNotes(
      limit: pageSize,
      startAfter: lastDocument,
    );

    // Save to local cache (mark as synced)
    final localNotes = remoteNotes.map((note) {
      return NoteLocal(
        id: note.id,
        title: note.title,
        content: note.content,
        category: note.category,
        timestamp: (note.timestamp).toDate(),
        isSynced: true,
      );
    }).toList();

    await _localDataSource.saveNotes(localNotes);

    // IMPORTANT: Return merged data from cache (includes both remote + unsynced local)
    return await getNotesFromCache();
  }

  /// Add a new note
  Future<void> addNote({
    required String title,
    required String content,
    String? category,
    required bool isOnline,
  }) async {
    final timestamp = DateTime.now();
    final id = timestamp.millisecondsSinceEpoch.toString();

    final localNote = NoteLocal(
      id: id,
      title: title,
      content: content,
      category: category,
      timestamp: timestamp,
      isSynced: false,
    );

    // Always save locally first
    await _localDataSource.saveNote(localNote);

    // Try to sync to remote if online
    if (isOnline) {
      try {
        await _remoteDataSource.addNote(
          id: id,
          title: title,
          content: content,
          category: category,
          timestamp: timestamp,
        );

        // Mark as synced
        localNote.isSynced = true;
        await _localDataSource.updateNote(localNote);
      } catch (e) {
        // Will be synced later
        rethrow;
      }
    }
  }

  /// Update an existing note
  Future<void> updateNote({
    required String id,
    required String title,
    required String content,
    String? category,
    required bool isOnline,
  }) async {
    final timestamp = DateTime.now();

    final localNote = await _localDataSource.getNoteById(id);
    if (localNote == null) return;

    localNote.title = title;
    localNote.content = content;
    localNote.category = category;
    localNote.timestamp = timestamp;
    localNote.isSynced = false;

    await _localDataSource.updateNote(localNote);

    if (isOnline) {
      try {
        await _remoteDataSource.updateNote(
          id: id,
          title: title,
          content: content,
          category: category,
          timestamp: timestamp,
        );

        localNote.isSynced = true;
        await _localDataSource.updateNote(localNote);
      } catch (e) {
        // Will be synced later
        rethrow;
      }
    }
  }

  /// Delete a note
  Future<void> deleteNote({required String id, required bool isOnline}) async {
    await _localDataSource.deleteNote(id);

    if (isOnline) {
      try {
        await _remoteDataSource.deleteNote(id);
      } catch (e) {
        // Already deleted locally
        rethrow;
      }
    }
  }

  /// Delete all notes in a category
  Future<void> deleteCategoryAndNotes({
    required String category,
    required bool isOnline,
  }) async {
    final notesInCategory = await _localDataSource.getNotesByCategory(category);

    for (final note in notesInCategory) {
      await _localDataSource.deleteNote(note.id);
    }

    if (isOnline) {
      try {
        await _remoteDataSource.deleteNotesByCategory(
          notesInCategory.map((n) => n.id).toList(),
        );
      } catch (e) {
        // Already deleted locally
        rethrow;
      }
    }
  }

  /// Clear all notes
  Future<void> clearAllNotes({required bool isOnline}) async {
    final allNotes = await _localDataSource.getAllNotes();
    await _localDataSource.clearAll();

    if (isOnline) {
      try {
        await _remoteDataSource.deleteNotesByCategory(
          allNotes.map((n) => n.id).toList(),
        );
      } catch (e) {
        // Already cleared locally
        rethrow;
      }
    }
  }

  /// Sync unsynced local notes to remote
  Future<void> syncUnsyncedNotes() async {
    final unsyncedNotes = await _localDataSource.getUnsyncedNotes();

    if (unsyncedNotes.isEmpty) return;

    for (final note in unsyncedNotes) {
      try {
        await _remoteDataSource.addNote(
          id: note.id,
          title: note.title,
          content: note.content,
          category: note.category,
          timestamp: note.timestamp,
        );

        note.isSynced = true;
        await _localDataSource.updateNote(note);
      } catch (e) {
        // Continue with next note
        continue;
      }
    }
  }

  /// Listen to real-time updates from remote
  Stream<List<Note>> watchNotes() {
    return _remoteDataSource.watchNotes();
  }

  /// Get note categories
  Future<List<String>> getCategories() async {
    final notes = await getNotesFromCache();
    final categorySet = <String>{};

    for (final note in notes) {
      if (note.category != null && note.category!.isNotEmpty) {
        categorySet.add(note.category!);
      }
    }

    return categorySet.toList()..sort();
  }
}
