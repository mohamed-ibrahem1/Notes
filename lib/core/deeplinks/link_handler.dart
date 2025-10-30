import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';

import '../../presentation/views/add_edit_note_page.dart';
import '../../presentation/views/main_scaffold.dart';

/// Listens for incoming deep links and navigates accordingly.
///
/// Supported custom scheme: notes://
/// - notes://tasks -> open Tasks tab
/// - notes://notes -> open Notes tab
/// - notes://notes/add?category=Work -> open Add Note prefilled category
class LinkHandler extends StatefulWidget {
  final Widget child;

  const LinkHandler({super.key, required this.child});

  @override
  State<LinkHandler> createState() => _LinkHandlerState();
}

class _LinkHandlerState extends State<LinkHandler> {
  StreamSubscription? _sub;
  bool _handledInitial = false;
  late final AppLinks _appLinks;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _handleInitialLink();
    _sub = _appLinks.uriLinkStream.listen(
      (uri) {
        if (!mounted) return;
        _navigateForUri(uri);
      },
      onError: (err) {
        debugPrint('Deep link stream error: $err');
      },
    );
  }

  Future<void> _handleInitialLink() async {
    if (_handledInitial) return;
    _handledInitial = true;
    try {
      final uri = await _appLinks.getInitialLink();
      if (!mounted || uri == null) return;
      _navigateForUri(uri);
    } catch (e) {
      debugPrint('Failed to get initial URI: $e');
    }
  }

  void _navigateForUri(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'notes') {
      // Ignore unknown schemes for now
      return;
    }

    final path = uri.path.toLowerCase();
    // Normalize leading slash
    final normalized = path.startsWith('/') ? path.substring(1) : path;

    if (normalized == 'tasks') {
      _openMain(index: 0);
      return;
    }
    if (normalized == 'notes') {
      _openMain(index: 1);
      return;
    }
    if (normalized.startsWith('notes/add')) {
      final category = uri.queryParameters['category'];
      _openAddNote(category: category);
      return;
    }

    // Default: open app root (tasks)
    _openMain(index: 0);
  }

  void _openMain({required int index}) {
    // Replace current stack with MainScaffold at the desired tab
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => MainScaffold(initialIndex: index)),
      (route) => false,
    );
  }

  void _openAddNote({String? category}) {
    // Ensure main is visible, then push add note
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScaffold(initialIndex: 1)),
      (route) => false,
    );
    // Push after first frame to ensure Navigator has the base route
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AddEditNotePage(initialCategory: category),
        ),
      );
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
