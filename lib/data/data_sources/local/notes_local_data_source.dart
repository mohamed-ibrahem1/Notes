import 'package:hive_flutter/hive_flutter.dart';

import '../../../models/note_local.dart';

/// Local data source for notes using Hive database.
///
/// Responsible for all local database operations.
class NotesLocalDataSource {
  Box<NoteLocal>? _notesBox;

  bool get isInitialized => _notesBox != null;

  /// Initialize the local database
  Future<void> initialize() async {
    _notesBox = await Hive.openBox<NoteLocal>('notes');
  }

  /// Get all notes from local storage
  Future<List<NoteLocal>> getAllNotes() async {
    if (_notesBox == null) return [];
    return _notesBox!.values.toList();
  }

  /// Get a note by ID
  Future<NoteLocal?> getNoteById(String id) async {
    if (_notesBox == null) return null;
    return _notesBox!.get(id);
  }

  /// Get notes by category
  Future<List<NoteLocal>> getNotesByCategory(String category) async {
    if (_notesBox == null) return [];
    return _notesBox!.values
        .where((note) => note.category == category)
        .toList();
  }

  /// Get unsynced notes
  Future<List<NoteLocal>> getUnsyncedNotes() async {
    if (_notesBox == null) return [];
    return _notesBox!.values.where((note) => !note.isSynced).toList();
  }

  /// Save a single note
  Future<void> saveNote(NoteLocal note) async {
    if (_notesBox == null) return;
    await _notesBox!.put(note.id, note);
  }

  /// Save multiple notes
  Future<void> saveNotes(List<NoteLocal> notes) async {
    if (_notesBox == null) return;
    final Map<String, NoteLocal> notesMap = {
      for (var note in notes) note.id: note,
    };
    await _notesBox!.putAll(notesMap);
  }

  /// Update a note
  Future<void> updateNote(NoteLocal note) async {
    if (_notesBox == null) return;
    await note.save();
  }

  /// Delete a note by ID
  Future<void> deleteNote(String id) async {
    if (_notesBox == null) return;
    await _notesBox!.delete(id);
  }

  /// Delete multiple notes by IDs
  Future<void> deleteNotes(List<String> ids) async {
    if (_notesBox == null) return;
    await _notesBox!.deleteAll(ids);
  }

  /// Clear all notes
  Future<void> clearAll() async {
    if (_notesBox == null) return;
    await _notesBox!.clear();
  }

  /// Get the number of notes in storage
  int get notesCount => _notesBox?.length ?? 0;
}
