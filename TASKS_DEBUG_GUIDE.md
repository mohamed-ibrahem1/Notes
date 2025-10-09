# Tasks Sync Debugging Guide

## 🔍 Problem: Tasks Not Syncing Between Devices

### Quick Diagnostic Steps

#### Step 1: Check Console Output
When you run the app, you should see these messages in the console:

```
Hive initialized for tasks, isOnline: true
Real-time sync enabled for tasks
Loaded X tasks from Firestore (all tasks)
Loaded X tasks from local cache
```

**If you DON'T see "Real-time sync enabled for tasks"**, that's the problem!

#### Step 2: Test Task Addition

1. Add a task on Device A
2. Check console for:
   ```
   Task added and synced to Firestore
   ```
3. On Device B, check console for:
   ```
   Real-time: added task [task-id]
   Real-time sync: 1 task changes processed
   ```

#### Step 3: Check Firestore Dashboard

1. Go to Firebase Console → Firestore Database
2. Look for `tasks` collection
3. Verify tasks are being saved with:
   - `description` field
   - `done` field (boolean)
   - `timestamp` field (timestamp)

### Common Issues & Fixes

#### Issue 1: Real-time sync not enabling

**Symptom**: No "Real-time sync enabled for tasks" message

**Possible Causes**:
1. Device is offline when app starts
2. Firestore connection issue
3. `enableRealtimeSync()` not being called

**Fix**: Add debug logging to `initializeLocal()`:

```dart
// In tasks_provider.dart, initializeLocal() method:
if (_isOnline) {
  print('DEBUG: About to enable real-time sync for tasks');
  enableRealtimeSync();
  print('DEBUG: enableRealtimeSync() called');
} else {
  print('DEBUG: Device is offline, real-time sync NOT enabled');
}
```

#### Issue 2: Tasks added but not syncing

**Symptom**: Tasks appear on the device where they're created but not on other devices

**Check**:
1. Verify task is in Firestore (check Firebase Console)
2. Check if other device is online
3. Verify real-time listener is active

**Debug**: Add this to `addTask()` method:

```dart
if (_isOnline) {
  try {
    await _firestore.collection('tasks').doc(id).set({
      'description': description,
      'done': false,
      'timestamp': Timestamp.fromDate(timestamp),
    });
    
    print('DEBUG: Task saved to Firestore with ID: $id');
    print('DEBUG: Description: $description');
    print('DEBUG: Timestamp: $timestamp');
    
  } catch (e) {
    print('DEBUG ERROR: Failed to save task to Firestore: $e');
  }
}
```

#### Issue 3: Stream subscription being cancelled

**Symptom**: Sync works initially but stops after a while

**Check**: Verify `_tasksStreamSubscription` is not null:

Add to `enableRealtimeSync()`:

```dart
void enableRealtimeSync() {
  print('DEBUG: enableRealtimeSync called');
  print('DEBUG: Current subscription status: ${_tasksStreamSubscription != null ? "active" : "null"}');
  
  if (_tasksStreamSubscription != null) {
    print('DEBUG: Subscription already exists, returning early');
    return;
  }
  
  // ... rest of method
}
```

### Manual Sync Test

Add a manual sync button to test if the connection works:

```dart
// Add to TasksProvider class:
Future<void> manualSyncTest() async {
  print('=== MANUAL SYNC TEST START ===');
  print('isOnline: $_isOnline');
  print('Stream subscription: ${_tasksStreamSubscription != null ? "active" : "null"}');
  
  try {
    final snapshot = await _firestore
        .collection('tasks')
        .orderBy('timestamp', descending: true)
        .get();
    
    print('Firestore tasks count: ${snapshot.docs.length}');
    for (var doc in snapshot.docs) {
      print('  Task ${doc.id}: ${doc.data()['description']}');
    }
    
    print('Local cache tasks count: ${_tasksBox.length}');
    for (var task in _tasksBox.values) {
      print('  Local task ${task.id}: ${task.description}');
    }
    
  } catch (e) {
    print('ERROR in manual sync: $e');
  }
  
  print('=== MANUAL SYNC TEST END ===');
}
```

### Complete Debug Version of enableRealtimeSync()

Replace your current `enableRealtimeSync()` with this debug version:

```dart
void enableRealtimeSync() {
  print('🔄 DEBUG: enableRealtimeSync() called');
  print('🔄 DEBUG: isOnline = $_isOnline');
  print('🔄 DEBUG: Current subscription = ${_tasksStreamSubscription != null ? "EXISTS" : "NULL"}');
  
  if (_tasksStreamSubscription != null) {
    print('⚠️ DEBUG: Subscription already exists, exiting early');
    return;
  }

  print('🔄 DEBUG: Setting up new Firestore listener...');
  
  _tasksStreamSubscription = _firestore
      .collection('tasks')
      .orderBy('timestamp', descending: true)
      .snapshots()
      .listen(
        (snapshot) async {
          print('📥 DEBUG: Snapshot received with ${snapshot.docs.length} total docs');
          print('📥 DEBUG: Document changes: ${snapshot.docChanges.length}');
          
          try {
            // Process only document changes (more efficient)
            for (var change in snapshot.docChanges) {
              print('📝 DEBUG: Processing change type: ${change.type.name}');
              
              final data = change.doc.data();
              if (data == null) {
                print('⚠️ DEBUG: Change doc data is null, skipping');
                continue;
              }

              print('📝 DEBUG: Task ID: ${change.doc.id}');
              print('📝 DEBUG: Description: ${data['description']}');
              
              final timestamp = (data['timestamp'] as Timestamp).toDate();

              switch (change.type) {
                case DocumentChangeType.added:
                case DocumentChangeType.modified:
                  print('✅ DEBUG: ${change.type.name} - Updating local cache');
                  
                  // Update or add to local cache
                  await _tasksBox.put(
                    change.doc.id,
                    TaskLocal(
                      id: change.doc.id,
                      description: data['description'] ?? '',
                      done: data['done'] ?? false,
                      timestamp: timestamp,
                      isSynced: true,
                    ),
                  );
                  print('✅ DEBUG: Local cache updated for ${change.doc.id}');
                  break;
                  
                case DocumentChangeType.removed:
                  print('🗑️ DEBUG: removed - Deleting from local cache');
                  await _tasksBox.delete(change.doc.id);
                  print('🗑️ DEBUG: Local cache deleted for ${change.doc.id}');
                  break;
              }
            }

            print('🔄 DEBUG: Updating in-memory list...');
            
            // Update in-memory list from local cache
            _tasks = _tasksBox.values
                .map((local) => Task(
                      id: local.id,
                      description: local.description,
                      done: local.done,
                      timestamp: Timestamp.fromDate(local.timestamp),
                    ))
                .toList()
              ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

            print('🔄 DEBUG: In-memory list now has ${_tasks.length} tasks');
            print('🔄 DEBUG: Calling notifyListeners()');
            
            notifyListeners();

            if (snapshot.docChanges.isNotEmpty) {
              print('✅ Real-time sync: ${snapshot.docChanges.length} task changes processed');
            }
          } catch (e) {
            print('❌ ERROR in real-time task sync: $e');
            print('❌ Stack trace: ${StackTrace.current}');
          }
        },
        onError: (error) {
          print('❌ Real-time sync error for tasks: $error');
        },
      );

  print('✅ Real-time sync enabled for tasks');
  print('✅ Listener is now active and waiting for changes...');
}
```

### Testing Checklist

- [ ] Console shows "Hive initialized for tasks, isOnline: true"
- [ ] Console shows "Real-time sync enabled for tasks"  
- [ ] Console shows "Loaded X tasks from Firestore (all tasks)"
- [ ] When adding task: "Task added and synced to Firestore"
- [ ] On other device: "Real-time: added task [id]"
- [ ] On other device: "Real-time sync: 1 task changes processed"
- [ ] Firebase Console shows task in `tasks` collection
- [ ] Task appears in UI on both devices

### If Still Not Working

1. **Clean restart both apps**:
   ```bash
   flutter clean
   flutter pub get
   flutter run -d windows
   ```

2. **Check Firestore Security Rules**:
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /tasks/{taskId} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

3. **Verify Authentication**:
   - Make sure both devices are signed in with the same user
   - Check Firebase Console → Authentication

4. **Network Issues**:
   - Verify both devices can reach Firebase
   - Check firewall settings
   - Try mobile hotspot if on corporate network

### Expected Timeline

- **Task creation**: Immediate on Device A
- **Firestore save**: < 500ms
- **Real-time trigger**: < 100ms
- **Device B update**: < 1 second total

If it takes longer than 2-3 seconds, there's a network or configuration issue.

