import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/data_sources/local/notes_local_data_source.dart';
import '../../data/data_sources/local/tasks_local_data_source.dart';
import '../../data/data_sources/remote/auth_remote_data_source.dart';
import '../../data/data_sources/remote/notes_remote_data_source.dart';
import '../../data/data_sources/remote/tasks_remote_data_source.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/notes_repository.dart';
import '../../data/repositories/tasks_repository.dart';
import '../../presentation/view_models/auth_view_model.dart';
import '../../presentation/view_models/notes_view_model.dart';
import '../../presentation/view_models/tasks_view_model.dart';
import '../../presentation/view_models/habits_view_model.dart';
import '../../providers/habits_provider.dart';
import '../services/connectivity_service.dart';

/// Dependency injection container.
///
/// Centralizes the creation and management of dependencies.
/// Implements the Service Locator pattern.
class DependencyContainer {
  // Services
  late final ConnectivityService _connectivityService;

  // Data sources - Local
  late final NotesLocalDataSource _notesLocalDataSource;
  late final TasksLocalDataSource _tasksLocalDataSource;

  // Data sources - Remote
  late final NotesRemoteDataSource _notesRemoteDataSource;
  late final TasksRemoteDataSource _tasksRemoteDataSource;
  late final AuthRemoteDataSource _authRemoteDataSource;

  // Repositories
  late final NotesRepository _notesRepository;
  late final TasksRepository _tasksRepository;
  late final AuthRepository _authRepository;

  // Providers
  late final HabitsProvider _habitsProvider;

  DependencyContainer._internal();

  static final DependencyContainer _instance = DependencyContainer._internal();

  factory DependencyContainer() => _instance;

  /// Initialize all dependencies
  Future<void> initialize() async {
    // Initialize services
    _connectivityService = ConnectivityService(connectivity: Connectivity());
    await _connectivityService.initialize();

    // Initialize local data sources
    _notesLocalDataSource = NotesLocalDataSource();
    await _notesLocalDataSource.initialize();

    _tasksLocalDataSource = TasksLocalDataSource();
    await _tasksLocalDataSource.initialize();

    // Initialize remote data sources
    _notesRemoteDataSource = NotesRemoteDataSource(
      firestore: FirebaseFirestore.instance,
    );

    _tasksRemoteDataSource = TasksRemoteDataSource(
      firestore: FirebaseFirestore.instance,
    );

    _authRemoteDataSource = AuthRemoteDataSource(auth: FirebaseAuth.instance);

    // Initialize repositories
    _notesRepository = NotesRepository(
      localDataSource: _notesLocalDataSource,
      remoteDataSource: _notesRemoteDataSource,
    );

    _tasksRepository = TasksRepository(
      localDataSource: _tasksLocalDataSource,
      remoteDataSource: _tasksRemoteDataSource,
    );

    _authRepository = AuthRepository(remoteDataSource: _authRemoteDataSource);

    // Initialize providers
    _habitsProvider = HabitsProvider();
  }

  // Getters for dependencies
  ConnectivityService get connectivityService => _connectivityService;
  NotesRepository get notesRepository => _notesRepository;
  TasksRepository get tasksRepository => _tasksRepository;
  AuthRepository get authRepository => _authRepository;

  // Factory methods for view models
  NotesViewModel createNotesViewModel() {
    return NotesViewModel(
      repository: _notesRepository,
      localDataSource: _notesLocalDataSource,
      connectivityService: _connectivityService,
    );
  }

  TasksViewModel createTasksViewModel() {
    return TasksViewModel(
      repository: _tasksRepository,
      localDataSource: _tasksLocalDataSource,
      connectivityService: _connectivityService,
    );
  }

  AuthViewModel createAuthViewModel() {
    return AuthViewModel(repository: _authRepository);
  }

  HabitsViewModel createHabitsViewModel() {
    return HabitsViewModel(provider: _habitsProvider);
  }

  void dispose() {
    _connectivityService.dispose();
  }
}
