import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/note.dart';
import '../view_models/notes_view_model.dart';

class AddEditNotePage extends StatefulWidget {
  final Note? note;
  final String? initialCategory;

  const AddEditNotePage({super.key, this.note, this.initialCategory});

  @override
  State<AddEditNotePage> createState() => _AddEditNotePageState();
}

class _AddEditNotePageState extends State<AddEditNotePage> {
  late final TextEditingController _titleController;
  late final quill.QuillController _quillController;
  late final FocusNode _editorFocusNode;
  late final ScrollController _scrollController;
  bool _isLoading = false;
  bool _isBoldActive = false;
  bool _hasUndo = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _editorFocusNode = FocusNode();
    _scrollController = ScrollController();

    // Initialize Quill controller with existing content or empty
    if (widget.note?.content != null && widget.note!.content.isNotEmpty) {
      try {
        // Try to parse as Quill delta JSON
        final delta = quill.Document.fromJson(jsonDecode(widget.note!.content));
        _quillController = quill.QuillController(
          document: delta,
          selection: const TextSelection.collapsed(offset: 0),
        );
      } catch (e) {
        // If parsing fails, treat as plain text
        _quillController = quill.QuillController.basic();
        _quillController.document.insert(0, widget.note!.content);
      }
    } else {
      _quillController = quill.QuillController.basic();
    }

    // Listen to editor changes to update button states
    _quillController.addListener(_onEditorChange);
  }

  @override
  void dispose() {
    _quillController.removeListener(_onEditorChange);
    _titleController.dispose();
    _quillController.dispose();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onEditorChange() {
    // 1. Update Bold State
    final currentStyle = _quillController.getSelectionStyle();
    final isBold = currentStyle.attributes.containsKey(
      quill.Attribute.bold.key,
    );

    // 2. Update Undo State
    final hasUndo = _quillController.hasUndo;

    // Only rebuild if state changed
    if (_isBoldActive != isBold || _hasUndo != hasUndo) {
      setState(() {
        _isBoldActive = isBold;
        _hasUndo = hasUndo;
      });
    }
  }

  bool get _isEditing => widget.note != null;

  // Toggle bold formatting
  void _toggleBold() {
    final currentFormat = _quillController.getSelectionStyle().attributes;
    final isBold = currentFormat[quill.Attribute.bold.key] != null;

    if (isBold) {
      // ignore: deprecated_member_use
      _quillController.formatSelection(
        quill.Attribute.clone(quill.Attribute.bold, null),
      );
    } else {
      _quillController.formatSelection(quill.Attribute.bold);
    }

    setState(() {
      _isBoldActive = !isBold;
    });
  }

  // Insert divider line
  void _insertDivider() {
    final index = _quillController.selection.baseOffset;
    _quillController.document.insert(index, '\n─────────────────────────\n');
    _quillController.updateSelection(
      TextSelection.collapsed(offset: index + 27),
      quill.ChangeSource.local,
    );
  }

  // Undo
  void _undo() {
    _quillController.undo();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Note' : 'New Note',
          style: GoogleFonts.blackHanSans(
            textStyle: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        actions: [
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              ),
            )
          else
            IconButton(
              onPressed: _saveNote,
              icon: const Icon(Icons.check),
              tooltip: _isEditing ? 'Update' : 'Save',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title field
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'Title',
                hintStyle: GoogleFonts.blackHanSans(
                  fontSize: 32,
                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              style: GoogleFonts.blackHanSans(
                fontSize: 32,
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 8),
            Divider(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              thickness: 1,
            ),
            const SizedBox(height: 16),
            // Quill Editor
            Expanded(
              child: quill.QuillEditor(
                scrollController: _scrollController,
                controller: _quillController,
                focusNode: _editorFocusNode,
                config: quill.QuillEditorConfig(
                  padding: EdgeInsets.zero,
                  placeholder: 'Start writing...',
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Bold Toggle Button
            FloatingActionButton(
              onPressed: _toggleBold,
              heroTag: 'bold_text',
              backgroundColor: _isBoldActive
                  ? colorScheme.primary
                  : colorScheme.primaryContainer,
              foregroundColor: _isBoldActive
                  ? colorScheme.onPrimary
                  : colorScheme.onPrimaryContainer,
              elevation: _isBoldActive ? 8 : 4,
              child: const Icon(Icons.format_bold, size: 28),
            ),
            const SizedBox(width: 16),
            // Divider Button
            FloatingActionButton(
              onPressed: _insertDivider,
              heroTag: 'divider',
              backgroundColor: colorScheme.secondaryContainer,
              foregroundColor: colorScheme.onSecondaryContainer,
              elevation: 4,
              child: const Icon(Icons.horizontal_rule, size: 28),
            ),
            const SizedBox(width: 16),
            // Undo Button
            FloatingActionButton(
              onPressed: _hasUndo ? _undo : null,
              heroTag: 'undo',
              backgroundColor: _hasUndo
                  ? colorScheme.tertiaryContainer
                  : colorScheme.surfaceContainerHighest,
              foregroundColor: _hasUndo
                  ? colorScheme.onTertiaryContainer
                  : colorScheme.onSurface.withValues(alpha: 0.38),
              elevation: _hasUndo ? 4 : 1,
              child: const Icon(Icons.undo, size: 28),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();

    // Get content as JSON (Quill delta format)
    final delta = _quillController.document.toDelta();
    final content = jsonEncode(delta.toJson());

    // Also get plain text for validation
    final plainText = _quillController.document.toPlainText().trim();

    final colorScheme = Theme.of(context).colorScheme;

    if (title.isEmpty || plainText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Title and content cannot be empty'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: colorScheme.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final notesViewModel = Provider.of<NotesViewModel>(
        context,
        listen: false,
      );

      if (_isEditing) {
        await notesViewModel.updateNote(
          id: widget.note!.id,
          title: title,
          content: content,
          category: widget.note!.category,
        );
      } else {
        await notesViewModel.addNote(
          title: title,
          content: content,
          category: widget.initialCategory,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Note updated successfully'
                  : 'Note added successfully',
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
