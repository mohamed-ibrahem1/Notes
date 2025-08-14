import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../providers/notes_provider.dart';
import 'add_edit_note_page.dart';
import 'notes_page.dart';

class NotesCategoryPage extends StatefulWidget {
  const NotesCategoryPage({super.key});

  @override
  State<NotesCategoryPage> createState() => _NotesCategoryPageState();
}

class _NotesCategoryPageState extends State<NotesCategoryPage> {
  bool _isInitialized = false;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _loadNotes();
      _isInitialized = true;
    }
  }

  Future<void> _loadNotes() async {
    final notesProvider = Provider.of<NotesProvider>(context, listen: false);
    await notesProvider.loadNotes();
  }

  void _onSearchChanged(String query) {
    final notesProvider = Provider.of<NotesProvider>(context, listen: false);
    notesProvider.searchNotes(query);
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    final notesProvider = Provider.of<NotesProvider>(context, listen: false);
    notesProvider.clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notes',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        ),
        actions: [
          Consumer<NotesProvider>(
            builder: (context, notesProvider, child) {
              if (notesProvider.notes.isNotEmpty) {
                return IconButton(
                  icon: const Icon(Icons.delete_sweep),
                  onPressed: () => _showClearAllDialog(context),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<NotesProvider>(
        builder: (context, notesProvider, child) {
          if (notesProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final categories = notesProvider.categories;

          return RefreshIndicator(
            onRefresh: _loadNotes,
            child: Column(
              children: [
                // Search Bar
                Container(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: notesProvider.isSearching
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: _clearSearch,
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ),

                // Content
                Expanded(
                  child: notesProvider.isSearching
                      ? _buildSearchResults(notesProvider)
                      : _buildCategoryList(notesProvider),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Transform.scale(
        scale: 1.25,
        child: FloatingActionButton(
          onPressed: () => _showCreateCategoryDialog(context),
          child: const Icon(Icons.add, size: 40),
        ),
      ),
    );
  }

  Widget _buildSearchResults(NotesProvider notesProvider) {
    if (notesProvider.searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No results found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different keywords',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: notesProvider.searchResults.length,
      itemBuilder: (context, index) {
        final note = notesProvider.searchResults[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.note, size: 24),
            title: Text(
              note.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note.category != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      note.category!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _navigateToEditNote(context, note),
          ),
        );
      },
    );
  }

  Widget _buildCategoryList(NotesProvider notesProvider) {
    final categories = notesProvider.categories;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // All Notes card
        Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const Icon(Icons.note, size: 32),
            title: const Text(
              'All Notes',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${notesProvider.notes.length} notes'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _navigateToNotes(context, null),
          ),
        ),

        // Categories section
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Categories',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...categories.map((category) {
            final notesCount = notesProvider
                .getNotesByCategory(category)
                .length;
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.folder, size: 28),
                title: Text(
                  category,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text('$notesCount notes'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                        size: 20,
                      ),
                      onPressed: () => _showDeleteCategoryDialog(
                        context,
                        category,
                        notesCount,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios),
                  ],
                ),
                onTap: () => _navigateToNotes(context, category),
              ),
            );
          }).toList(),
        ],

        // Empty state
        if (categories.isEmpty && notesProvider.notes.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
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
                    'Create your first note to get started',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _navigateToNotes(BuildContext context, String? category) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NotesPage(category: category)),
    );
  }

  void _navigateToEditNote(BuildContext context, Note note) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddEditNotePage(note: note)),
    );
  }

  Future<void> _showClearAllDialog(BuildContext context) async {
    final notesProvider = Provider.of<NotesProvider>(context, listen: false);
    final notesCount = notesProvider.notes.length;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear All Notes'),
        content: Text('This will delete all $notesCount notes. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await notesProvider.clearAllNotes();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('All notes cleared')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to clear notes')),
          );
        }
      }
    }
  }

  Future<void> _showDeleteCategoryDialog(
    BuildContext context,
    String category,
    int notesCount,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "$category"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This will permanently delete:'),
            const SizedBox(height: 8),
            Text('• The "$category" category'),
            Text('• All $notesCount notes in this category'),
            const SizedBox(height: 16),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        final notesProvider = Provider.of<NotesProvider>(
          context,
          listen: false,
        );
        await notesProvider.deleteCategoryAndNotes(category);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Category "$category" deleted'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to delete category')),
          );
        }
      }
    }
  }

  Future<void> _showCreateCategoryDialog(BuildContext context) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom,
        ),
        child: const _CreateCategoryBottomSheet(),
      ),
    );

    if (result != null && result.trim().isNotEmpty && mounted) {
      // Navigate to notes page with the new category
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NotesPage(category: result.trim()),
        ),
      );
    }
  }
}

class _CreateCategoryBottomSheet extends StatefulWidget {
  const _CreateCategoryBottomSheet();

  @override
  State<_CreateCategoryBottomSheet> createState() =>
      _CreateCategoryBottomSheetState();
}

class _CreateCategoryBottomSheetState
    extends State<_CreateCategoryBottomSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Title
          Text(
            'Create Category',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          // Text field
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Category name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.folder),
            ),
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => _submitCategory(),
          ),
          const SizedBox(height: 24),
          // Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _submitCategory,
                child: const Text('Create'),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _submitCategory() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      Navigator.of(context).pop(text);
    }
  }
}
