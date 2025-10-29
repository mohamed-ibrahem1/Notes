import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';

import 'app_loading_screen.dart';

class BiometricAuthScreen extends StatefulWidget {
  const BiometricAuthScreen({Key? key}) : super(key: key);

  @override
  State<BiometricAuthScreen> createState() => _BiometricAuthScreenState();
}

class _BiometricAuthScreenState extends State<BiometricAuthScreen>
    with TickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _isBiometricAvailable = false;
  List<BiometricType> _availableBiometrics = [];
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Check if current platform supports biometrics
  bool get _isPlatformSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isWindows;
  }

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    if (_isPlatformSupported) {
      _checkBiometricAvailability();
    } else {
      // For unsupported platforms, skip directly to main app
      Future.delayed(const Duration(milliseconds: 1000), _navigateToMainApp);
    }
  }

  void _setupAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometricAvailability() async {
    if (!_isPlatformSupported) {
      setState(() {
        _isBiometricAvailable = false;
      });
      return;
    }

    try {
      final bool isAvailable = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      final List<BiometricType> availableBiometrics = await _localAuth
          .getAvailableBiometrics();

      setState(() {
        _isBiometricAvailable = isAvailable && isDeviceSupported;
        _availableBiometrics = availableBiometrics;
      });

      // Auto-trigger authentication if biometrics are available
      if (_isBiometricAvailable && _availableBiometrics.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _authenticateWithBiometrics();
        });
      }
    } catch (e) {
      debugPrint('Error checking biometric availability: $e');
      setState(() {
        _isBiometricAvailable = false;
      });

      // For Windows, if biometric check fails, continue to app
      if (Platform.isWindows) {
        Future.delayed(const Duration(milliseconds: 1000), _navigateToMainApp);
      }
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (_isAuthenticating || !_isPlatformSupported) return;

    setState(() {
      _isAuthenticating = true;
    });

    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to access the app',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (didAuthenticate) {
        if (mounted) {
          // Add a small delay before navigation to ensure proper cleanup
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) {
            _navigateToMainApp();
          }
        }
      }
    } on PlatformException catch (e) {
      debugPrint('Authentication error: $e');
      if (mounted) {
        _handleAuthenticationError(e);
      }
    } catch (e) {
      debugPrint('Unexpected authentication error: $e');
      if (mounted) {
        _navigateToMainApp(); // Fallback for Windows
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  void _handleAuthenticationError(PlatformException e) {
    String message = 'Authentication failed';

    switch (e.code) {
      case 'no_fragment_activity':
        message = 'Device configuration issue. Please restart the app.';
        break;
      case auth_error.notAvailable:
        message = 'Biometric authentication not available';
        break;
      case auth_error.notEnrolled:
        message = 'No biometrics enrolled on this device';
        break;
      case auth_error.lockedOut:
        message = 'Too many failed attempts. Please try again later';
        break;
      case auth_error.permanentlyLockedOut:
        message = 'Biometric authentication permanently disabled';
        break;
      case auth_error.otherOperatingSystem:
        message = 'Biometric authentication not supported on this platform';
        break;
      case 'UserCancel':
      case 'user_cancel':
        message = 'Authentication cancelled by user';
        break;
      case 'NotImplementedError':
      case 'MissingPluginException':
        message = 'Biometric authentication not supported on this platform';
        // Auto-navigate for Windows when not supported
        if (Platform.isWindows) {
          Future.delayed(
            const Duration(milliseconds: 1000),
            _navigateToMainApp,
          );
          return;
        }
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'Continue',
          textColor: Colors.white,
          onPressed: () {
            if (e.code != 'no_fragment_activity') {
              _navigateToMainApp();
            } else {
              _navigateToMainApp();
            }
          },
        ),
      ),
    );
  }

  void _navigateToMainApp() {
    if (!mounted) return;

    // Navigate to loading screen which will handle data loading
    Future.microtask(() {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AppLoadingScreen()),
        );
      }
    });
  }

  String _getBiometricIcon() {
    if (!_isPlatformSupported) return '💻';

    if (_availableBiometrics.contains(BiometricType.face)) {
      return '👤';
    } else if (_availableBiometrics.contains(BiometricType.fingerprint)) {
      return '👆';
    } else if (_availableBiometrics.contains(BiometricType.iris)) {
      return '👁️';
    }
    return '🔒';
  }

  String _getBiometricText() {
    if (!_isPlatformSupported) return 'Windows Hello';

    if (_availableBiometrics.contains(BiometricType.face)) {
      return 'Face ID';
    } else if (_availableBiometrics.contains(BiometricType.fingerprint)) {
      return 'Fingerprint';
    } else if (_availableBiometrics.contains(BiometricType.iris)) {
      return 'Iris Scan';
    }
    return 'Biometric Authentication';
  }

  @override
  Widget build(BuildContext context) {
    // For unsupported platforms, show a simple loading screen
    if (!_isPlatformSupported) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Title
                    Text(
                      'Notes & Tasks Manager',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Secure access to your personal workspace',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 80),

                    // Platform-specific status message for Windows
                    if (Platform.isWindows && !_isBiometricAvailable)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.computer,
                              size: 48,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Windows Platform',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Biometric features may be limited',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.7),
                                  ),
                            ),
                          ],
                        ),
                      ),

                    // Biometric Icon (for other platforms)
                    if (!Platform.isWindows || _isBiometricAvailable) ...[
                      if (_isBiometricAvailable)
                        AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _isAuthenticating
                                  ? _pulseAnimation.value
                                  : 1.0,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.1),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 3,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    _getBiometricIcon(),
                                    style: const TextStyle(fontSize: 48),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      else
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(
                              context,
                            ).colorScheme.error.withOpacity(0.1),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.error,
                              width: 3,
                            ),
                          ),
                          child: const Center(
                            child: Icon(Icons.lock, size: 48),
                          ),
                        ),
                    ],

                    const SizedBox(height: 32),

                    // Status Text
                    if (_isBiometricAvailable) ...[
                      Text(
                        _getBiometricText(),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isAuthenticating
                            ? 'Authenticating...'
                            : 'Tap to authenticate',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ] else if (!Platform.isWindows) ...[
                      Text(
                        'Biometric Unavailable',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Please set up biometric authentication\nin your device settings',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],

                    const SizedBox(height: 48),

                    // Action Buttons
                    if (_isBiometricAvailable) ...[
                      ElevatedButton.icon(
                        onPressed: _isAuthenticating
                            ? null
                            : _authenticateWithBiometrics,
                        icon: _isAuthenticating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.fingerprint),
                        label: Text(
                          _isAuthenticating
                              ? 'Authenticating...'
                              : 'Authenticate',
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _navigateToMainApp,
                        child: const Text('Skip Authentication'),
                      ),
                    ] else ...[
                      ElevatedButton.icon(
                        onPressed: _navigateToMainApp,
                        icon: const Icon(Icons.login),
                        label: const Text('Continue to App'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (!Platform.isWindows) ...[
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: _checkBiometricAvailability,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Check Again'),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
