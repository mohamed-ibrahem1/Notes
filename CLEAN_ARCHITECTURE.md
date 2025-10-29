# Notes App - Clean Architecture

This application follows Flutter's recommended clean architecture principles for maintainability, scalability, and testability.

## Architecture Overview

The app is organized into three main layers following the **separation of concerns** principle:

### 1. **UI Layer** (`lib/screens/`, `lib/providers/`)
- **Responsibility**: Display data and handle user interactions
- **Components**:
  - **Screens/Widgets**: Pure Flutter UI components
  - **Providers** (ViewModels): Manage UI state using Provider pattern (MVVM)
- **Key Principles**:
  - Widgets should be lean and reusable
  - No direct access to data sources
  - Only communicates with the logic/repository layer

### 2. **Data Layer** (`lib/data/`)
- **Responsibility**: Manage data from various sources
- **Components**:
  - **Repositories**: Single source of truth for each data type
  - **Data Sources**: 
    - `local/` - Hive database operations
    - `remote/` - Firebase Firestore operations
- **Key Principles**:
  - Repository pattern for data abstraction
  - Single source of truth (SSOT)
  - No UI logic

### 3. **Core Layer** (`lib/core/`)
- **Responsibility**: Shared utilities and services
- **Components**:
  - **Services**: Connectivity, authentication, etc.
  - **Dependency Injection**: Centralized dependency management
  - **Design Tokens**: UI constants and themes
- **Key Principles**:
  - Reusable across the application
  - No dependencies on UI or data layers

## Project Structure

```
lib/
├── core/
│   ├── di/
│   │   └── dependency_container.dart    # Dependency injection
│   ├── services/
│   │   └── connectivity_service.dart    # Network connectivity
│   └── design_tokens.dart               # UI constants
├── data/
│   ├── data_sources/
│   │   ├── local/
│   │   │   └── notes_local_data_source.dart   # Hive operations
│   │   └── remote/
│   │       └── notes_remote_data_source.dart  # Firestore operations
│   └── repositories/
│       └── notes_repository.dart        # Single source of truth
├── models/
│   ├── note.dart                        # Remote data model
│   └── note_local.dart                  # Local data model (Hive)
├── providers/
│   ├── notes_provider.dart              # Original (deprecated)
│   └── notes_provider_clean.dart        # Clean architecture version
├── screens/
│   └── [UI components]
└── main.dart
```

## Key Architectural Patterns

### 1. **Repository Pattern**
- `NotesRepository` acts as the single source of truth
- Abstracts data sources from the UI
- Handles online/offline synchronization

### 2. **MVVM (Model-View-ViewModel)**
- **Model**: `Note`, `NoteLocal`
- **View**: Flutter widgets in `screens/`
- **ViewModel**: `NotesProvider` (manages state)

### 3. **Dependency Injection**
- `DependencyContainer` manages all dependencies
- Enables easy testing with mock implementations
- Centralized configuration

### 4. **Unidirectional Data Flow**
```
User Action → Provider (ViewModel) → Repository → Data Source
     ↑                                                  ↓
     └──────────── State Update ←────────────────────┘
```

## Data Flow Example

### Adding a Note:
1. User taps "Add Note" button (UI Layer)
2. Widget calls `notesProvider.addNote()` (ViewModel)
3. Provider calls `repository.addNote()` (Repository)
4. Repository:
   - Saves to local data source (Hive)
   - If online, syncs to remote data source (Firestore)
5. Repository returns result
6. Provider updates state
7. UI rebuilds with new data

## Offline-First Strategy

The app follows an **offline-first** approach:

1. **All operations happen locally first** (instant UI feedback)
2. **Background sync** when online
3. **Real-time updates** via Firestore streams when online
4. **Automatic conflict resolution** (last-write-wins)

## Benefits of This Architecture

### ✅ Maintainability
- Clear separation of concerns
- Easy to locate and fix bugs
- Changes in one layer don't affect others

### ✅ Scalability
- Multiple developers can work on different layers
- Easy to add new features
- Minimal code conflicts

### ✅ Testability
- Each component can be tested in isolation
- Mock implementations for testing
- No need for Firebase in unit tests

### ✅ Flexibility
- Easy to swap implementations (e.g., change from Hive to SQLite)
- Platform-specific implementations
- A/B testing different approaches

## Migration from Old Architecture

The original `NotesProvider` mixed all concerns (UI, business logic, data access). The new architecture separates these:

**Old (Mixed Concerns)**:
```dart
class NotesProvider {
  // Mixed: State, Firebase, Hive, Connectivity all in one
  late Box<NoteLocal> _notesBox;
  final FirebaseFirestore _firestore;
  bool _isOnline;
  
  Future<void> addNote() {
    // Direct Firebase and Hive calls
  }
}
```

**New (Clean Architecture)**:
```dart
// Separated concerns:

// Data Source - knows HOW to access data
class NotesLocalDataSource {
  Future<void> saveNote(NoteLocal note);
}

// Repository - knows WHAT data to access
class NotesRepository {
  Future<void> addNote({required String title, ...});
}

// Provider - knows WHEN to update UI
class NotesProvider {
  Future<void> addNote(String title, ...) {
    await _repository.addNote(title: title);
    notifyListeners();
  }
}
```

## Usage

### Initialization
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Initialize dependencies
  final di = DependencyContainer();
  await di.initialize();
  
  runApp(MyApp(di: di));
}
```

### Providing Dependencies
```dart
class MyApp extends StatelessWidget {
  final DependencyContainer di;
  
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => di.createNotesProvider(),
      child: MaterialApp(...),
    );
  }
}
```

## Testing

### Unit Testing a Repository
```dart
test('addNote saves to local and syncs to remote', () async {
  // Arrange
  final mockLocal = MockNotesLocalDataSource();
  final mockRemote = MockNotesRemoteDataSource();
  final repository = NotesRepository(
    localDataSource: mockLocal,
    remoteDataSource: mockRemote,
  );
  
  // Act
  await repository.addNote(
    title: 'Test',
    content: 'Content',
    isOnline: true,
  );
  
  // Assert
  verify(mockLocal.saveNote(any)).called(1);
  verify(mockRemote.addNote(any)).called(1);
});
```

## Future Improvements

1. **Use Cases Layer**: Add a business logic layer between providers and repositories
2. **Error Handling**: Implement custom exceptions and error states
3. **Logging**: Add structured logging for debugging
4. **Analytics**: Track user interactions and errors
5. **Caching Strategy**: Implement cache invalidation policies
6. **Pagination**: Improve pagination with proper cursor management

## References

- [Flutter App Architecture Guide](https://docs.flutter.dev/app-architecture/)
- [Flutter Architecture Concepts](https://docs.flutter.dev/app-architecture/concepts)
- [Clean Architecture by Robert C. Martin](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
