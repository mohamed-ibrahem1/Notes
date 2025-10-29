// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:notes/main.dart';
import 'package:notes/core/di/dependency_container.dart';
import 'package:notes/models/note_local.dart';
import 'package:notes/models/task_local.dart';

void main() {
  setUpAll(() async {
    // Initialize Firebase for testing
    TestWidgetsFlutterBinding.ensureInitialized();

    // Initialize Hive
    await Hive.initFlutter();
    Hive.registerAdapter(NoteLocalAdapter());
    Hive.registerAdapter(TaskLocalAdapter());
  });

  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Initialize dependency container
    final container = DependencyContainer();
    await container.initialize();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(container: container));

    // Verify that the app starts (basic smoke test)
    // You can add more specific tests based on your auth screen
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
