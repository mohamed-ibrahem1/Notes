import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design_tokens.dart';
import '../../core/quill_helper.dart';
import '../../models/note.dart';
import '../view_models/notes_view_model.dart';
import 'add_edit_note_page.dart';

class NotesPage extends StatefulWidget {
  final String? category;

  const NotesPage({super.key, this.category});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotesViewModel>().loadNotes(refresh: true);
    });

    // Add scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      // Load more when user scrolls to 90% of the list
      // Note: Pagination can be added back to the view model if needed
      // context.read<NotesViewModel>().loadMoreNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category ?? 'All Notes',
          style: GoogleFonts.blackHanSans(),
        ),
      ),
      body: Consumer<NotesViewModel>(
        builder: (context, NotesViewModel, child) {
          final filteredNotes = widget.category != null
              ? NotesViewModel.notes
                    .where((note) => note.category == widget.category)
                    .toList()
              : NotesViewModel.notes;

          if (NotesViewModel.isLoading && filteredNotes.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (filteredNotes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No notes yet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap the + button to create your first note',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount:
                filteredNotes.length + (NotesViewModel.hasMoreNotes ? 1 : 0),
            itemBuilder: (context, index) {
              // Show loading indicator at the end
              if (index == filteredNotes.length) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final note = filteredNotes[index];
              return Slidable(
                key: ValueKey(note.id),
                endActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: 0.25,
                  dismissible: DismissiblePane(
                    onDismissed: () {
                      _deleteNoteWithUndo(context, note);
                    },
                  ),
                  children: [
                    SlidableAction(
                      onPressed: (context) {
                        _deleteNoteWithUndo(context, note);
                      },
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      icon: Icons.delete,
                      label: 'Delete',
                      borderRadius: BorderRadius.circular(12),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ],
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: DesignTokens.spacing12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(
                      DesignTokens.radiusLarge,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => _navigateToEditNote(context, note),
                    borderRadius: BorderRadius.circular(
                      DesignTokens.radiusLarge,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(DesignTokens.spacing16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            note.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: DesignTokens.spacing8),
                          Linkify(
                            text: QuillHelper.deltaToPlainText(note.content),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                                ),
                            linkStyle: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              decoration: TextDecoration.underline,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            onOpen: (link) async {
                              final uri = Uri.parse(link.url);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                          const SizedBox(height: DesignTokens.spacing12),
                          Row(
                            children: [
                              Text(
                                _formatDate(note.timestamp.toDate()),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.5),
                                      letterSpacing: 0.2,
                                    ),
                              ),
                              if (note.category != null) ...[
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: DesignTokens.spacing12,
                                    vertical: DesignTokens.spacing4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(
                                      DesignTokens.radiusFull,
                                    ),
                                  ),
                                  child: Text(
                                    note.category!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToAddNote(context),
        icon: const Icon(Icons.add),
        label: const Text('New Note'),
        elevation: 2,
      ),
    );
  }

  void _navigateToAddNote(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditNotePage(initialCategory: widget.category),
      ),
    );
  }

  void _navigateToEditNote(BuildContext context, Note note) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddEditNotePage(note: note)),
    );
  }

  void _deleteNoteWithUndo(BuildContext context, Note note) {
    final notesViewModel = context.read<NotesViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    // Store note data before deletion
    final String noteTitle = note.title;
    final String noteContent = note.content;
    final String? noteCategory = note.category;

    // Delete the note immediately
    notesViewModel.deleteNote(note.id);

    // Show snackbar with undo option
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Note deleted: "${noteTitle.length > 30 ? '${noteTitle.substring(0, 30)}...' : noteTitle}"',
        ),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            // Restore the deleted note
            messenger.clearSnackBars();
            try {
              await notesViewModel.addNote(
                title: noteTitle,
                content: noteContent,
                category: noteCategory,
              );
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Note restored successfully'),
                  duration: Duration(seconds: 2),
                  backgroundColor: Colors.green,
                ),
              );
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Failed to restore note: $e'),
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
