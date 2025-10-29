import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Service that manages network connectivity state.
///
/// Single source of truth for connectivity status.
class ConnectivityService {
  final Connectivity _connectivity;
  bool _isOnline = true;

  StreamController<bool>? _connectivityController;

  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  bool get isOnline => _isOnline;

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    _connectivityController = StreamController<bool>.broadcast();

    // Check initial connectivity
    final result = await _connectivity.checkConnectivity();
    _isOnline = !result.contains(ConnectivityResult.none);

    // Monitor connectivity changes
    _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final wasOnline = _isOnline;
      _isOnline = !results.contains(ConnectivityResult.none);

      if (wasOnline != _isOnline) {
        _connectivityController?.add(_isOnline);
      }
    });
  }

  /// Stream of connectivity changes
  Stream<bool> get connectivityStream =>
      _connectivityController?.stream ?? const Stream.empty();

  void dispose() {
    _connectivityController?.close();
  }
}
