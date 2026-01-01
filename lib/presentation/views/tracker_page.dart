import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../view_models/habits_view_model.dart';
import 'habit_detail_page.dart';

class TrackerPage extends StatefulWidget {
  const TrackerPage({Key? key}) : super(key: key);

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _isInitialized = true;
      // Schedule the load for after the current frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadHabitsIfNeeded();
      });
    }
  }

  Future<void> _loadHabitsIfNeeded() async {
    final habitsViewModel = Provider.of<HabitsViewModel>(
      context,
      listen: false,
    );
    // Always load to ensure fresh data from local storage
    if (!habitsViewModel.isLoading) {
      await habitsViewModel.loadHabits();
    }
  }

  Future<void> _loadHabits() async {
    final habitsViewModel = Provider.of<HabitsViewModel>(
      context,
      listen: false,
    );
    await habitsViewModel.loadHabits();
  }

  void _showAddHabitBottomSheet(BuildContext context) {
    final textController = TextEditingController();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    DateTime? selectedStartDate;
    DateTime? selectedEndDate;
    bool enableDuration = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // M3 Handle bar (drag indicator)
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurfaceVariant.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // M3 Title with icon
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.track_changes,
                        color: colorScheme.onPrimaryContainer,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'New Habit',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // M3 Text field
                TextField(
                  controller: textController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Habit name',
                    labelStyle: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    hintText: 'Enter habit name...',
                    hintStyle: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: colorScheme.outline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: colorScheme.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: colorScheme.primary,
                        width: 2,
                      ),
                    ),
                    prefixIcon: Icon(
                      Icons.track_changes_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                  textInputAction: TextInputAction.done,
                  style: theme.textTheme.bodyLarge,
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      Provider.of<HabitsViewModel>(
                        context,
                        listen: false,
                      ).addHabit(
                        value.trim(),
                        startDate: enableDuration ? selectedStartDate : null,
                        endDate: enableDuration ? selectedEndDate : null,
                      );
                      Navigator.pop(context);
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Duration Challenge Section
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(
                          'Set Challenge Duration',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          'Add a time-based challenge',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        value: enableDuration,
                        onChanged: (value) {
                          setState(() {
                            enableDuration = value;
                            if (!value) {
                              selectedStartDate = null;
                              selectedEndDate = null;
                            }
                          });
                        },
                        activeThumbColor: colorScheme.primary,
                      ),

                      if (enableDuration) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.calendar_today,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          title: Text(
                            'Start Date',
                            style: theme.textTheme.bodyMedium,
                          ),
                          subtitle: Text(
                            selectedStartDate != null
                                ? '${selectedStartDate!.day}/${selectedStartDate!.month}/${selectedStartDate!.year}'
                                : 'Not set',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedStartDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() {
                                selectedStartDate = date;
                                // Auto-set end date if not set
                                if (selectedEndDate == null ||
                                    selectedEndDate!.isBefore(date)) {
                                  selectedEndDate = date.add(
                                    const Duration(days: 30),
                                  );
                                }
                              });
                            }
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.event,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          title: Text(
                            'End Date',
                            style: theme.textTheme.bodyMedium,
                          ),
                          subtitle: Text(
                            selectedEndDate != null
                                ? '${selectedEndDate!.day}/${selectedEndDate!.month}/${selectedEndDate!.year}'
                                : 'Not set',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  selectedEndDate ??
                                  (selectedStartDate != null
                                      ? selectedStartDate!.add(
                                          const Duration(days: 30),
                                        )
                                      : DateTime.now()),
                              firstDate: selectedStartDate ?? DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() {
                                selectedEndDate = date;
                              });
                            }
                          },
                        ),
                        if (selectedStartDate != null &&
                            selectedEndDate != null)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 20,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${selectedEndDate!.difference(selectedStartDate!).inDays + 1} day challenge',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _deleteHabitWithUndo(
    ScaffoldMessengerState scaffoldMessenger,
    HabitsViewModel habitsViewModel,
    ColorScheme colorScheme,
    String id,
    String title,
  ) {
    // Delete the habit
    habitsViewModel.deleteHabit(id);

    // Show snackbar with undo option
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Flexible(
              child: Text('Habit deleted: $title', textAlign: TextAlign.center),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () {
                // Re-add the habit
                habitsViewModel.addHabit(title);
                scaffoldMessenger.hideCurrentSnackBar();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Undo',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: colorScheme.surfaceContainerHighest,
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tracker',
          style: GoogleFonts.blackHanSans(
            textStyle: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: Consumer<HabitsViewModel>(
        builder: (context, habitsViewModel, child) {
          if (habitsViewModel.isLoading) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }

          if (habitsViewModel.habits.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.track_changes_outlined,
                      size: 64,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No habits yet',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your first habit to start tracking',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadHabits,
            color: colorScheme.primary,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: habitsViewModel.habits.length,
              itemBuilder: (context, index) {
                final habit = habitsViewModel.habits[index];
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final itemColorScheme = colorScheme;

                return Slidable(
                  key: ValueKey(habit.id),
                  endActionPane: ActionPane(
                    motion: const DrawerMotion(),
                    extentRatio: 0.25,
                    dismissible: DismissiblePane(
                      onDismissed: () {
                        // Delete immediately
                        habitsViewModel.deleteHabit(habit.id);

                        // Show snackbar with undo
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Habit deleted: ${habit.title}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  onPressed: () {
                                    habitsViewModel.addHabit(habit.title);
                                    scaffoldMessenger.hideCurrentSnackBar();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    'Undo',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor:
                                itemColorScheme.surfaceContainerHighest,
                            duration: const Duration(seconds: 3),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                    children: [
                      SlidableAction(
                        onPressed: (actionContext) {
                          _deleteHabitWithUndo(
                            scaffoldMessenger,
                            habitsViewModel,
                            itemColorScheme,
                            habit.id,
                            habit.title,
                          );
                        },
                        backgroundColor: colorScheme.error,
                        foregroundColor: colorScheme.onError,
                        icon: Icons.delete_outline,
                        label: 'Delete',
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ],
                  ),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: colorScheme.surfaceContainerHighest,
                    elevation: 0,

                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      title: Text(
                        habit.title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HabitDetailPage(habit: habit),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddHabitBottomSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('New Habit'),
      ),
    );
  }
}
