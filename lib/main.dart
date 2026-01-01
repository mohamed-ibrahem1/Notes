import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/di/dependency_container.dart';
import 'firebase_options.dart';
import 'models/note_local.dart';
import 'models/task_local.dart';
import 'models/habit_local.dart';
import 'models/habit_completion_local.dart';
import 'presentation/views/biometric_auth_screen.dart';
import 'presentation/views/windows_password_auth_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(NoteLocalAdapter());
  Hive.registerAdapter(TaskLocalAdapter());
  Hive.registerAdapter(HabitLocalAdapter());
  Hive.registerAdapter(HabitCompletionLocalAdapter());

  // Initialize dependency injection container
  final container = DependencyContainer();
  await container.initialize();

  runApp(MyApp(container: container));
}

class MyApp extends StatelessWidget {
  final DependencyContainer container;

  const MyApp({super.key, required this.container});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final viewModel = container.createNotesViewModel();
            viewModel.initialize();
            return viewModel;
          },
        ),
        ChangeNotifierProvider(create: (_) => container.createAuthViewModel()),
        ChangeNotifierProvider(
          create: (_) {
            final viewModel = container.createTasksViewModel();
            viewModel.initialize();
            return viewModel;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final viewModel = container.createHabitsViewModel();
            viewModel.initialize();
            return viewModel;
          },
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Notes & Tasks Manager',
        theme: ThemeData(
          colorScheme: const ColorScheme.dark(
            primary: Colors.white,
            secondary: Color(0xFFB3B3B3),
            surface: Color(0xFF121212),
            surfaceContainerHighest: Color(0xFF1C1C1C),
            surfaceContainer: Color(0xFF1E1E1E),
            surfaceContainerLow: Color(0xFF181818),
            error: Colors.redAccent,
            onPrimary: Colors.black,
            onSecondary: Color(0xFF121212),
            onSurface: Colors.white,
            onSurfaceVariant: Color(0xFFB3B3B3),
            outline: Color(0xFF3D3D3D),
            outlineVariant: Color(0xFF2A2A2A),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF121212),
          visualDensity: VisualDensity.compact,
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF121212),
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
          ),
          cardTheme: CardThemeData(
            color: const Color(0xFF1C1C1C),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: EdgeInsets.zero,
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.black,
            indicatorColor: Colors.white,
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(color: Colors.white, fontSize: 12),
            ),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: Colors.black);
              }
              return const IconThemeData(color: Colors.white);
            }),
          ),
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Colors.black,
            border: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white70),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white, width: 2),
            ),
            labelStyle: TextStyle(color: Colors.white70),
            hintStyle: TextStyle(color: Colors.white38),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.black,
            modalBackgroundColor: Colors.black,
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: Colors.black,
            titleTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            contentTextStyle: TextStyle(color: Colors.white70),
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: Colors.white,
            contentTextStyle: const TextStyle(color: Colors.black),
            actionTextColor: Colors.black,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: const ColorScheme.dark(
            primary: Colors.white,
            secondary: Colors.white70,
            surface: Colors.black,
            error: Colors.white70,
            onPrimary: Colors.black,
            onSecondary: Colors.black,
            onSurface: Colors.white,
            onError: Colors.black,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: Colors.black,
          useMaterial3: true,
        ),
        themeMode: ThemeMode.dark,
        home: _getAuthScreen(),
      ),
    );
  }

  // Determine which authentication screen to show based on platform
  Widget _getAuthScreen() {
    // Use password authentication for Windows desktop
    if (!kIsWeb && Platform.isWindows) {
      return const WindowsPasswordAuthScreen();
    }
    // Use biometric authentication for mobile and other platforms
    return const BiometricAuthScreen();
  }
}
