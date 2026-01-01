import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/habit.dart';
import '../view_models/habits_view_model.dart';
import 'habit_milestone_screen.dart';

class HabitDetailPage extends StatefulWidget {
  final Habit habit;

  const HabitDetailPage({Key? key, required this.habit}) : super(key: key);

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  late DateTime _currentMonth;
  Set<String> _completedDates = {}; // Store dates as "yyyy-MM-dd"
  int _previousCompletedCount = 0;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
    _loadCompletedDates();
    _syncCompletions();
  }

  void _loadCompletedDates() {
    final habitsViewModel = Provider.of<HabitsViewModel>(
      context,
      listen: false,
    );
    setState(() {
      _completedDates = habitsViewModel.getCompletedDates(widget.habit.id);
      _previousCompletedCount = _completedDates.length;
    });
  }

  void _syncCompletions() {
    final habitsViewModel = Provider.of<HabitsViewModel>(
      context,
      listen: false,
    );
    habitsViewModel.syncCompletions(widget.habit.id);
  }

  void _toggleDate(DateTime date) async {
    final dateKey = _formatDateKey(date);
    final habitsViewModel = Provider.of<HabitsViewModel>(
      context,
      listen: false,
    );

    await habitsViewModel.toggleCompletion(widget.habit.id, dateKey);

    setState(() {
      _completedDates = habitsViewModel.getCompletedDates(widget.habit.id);
    });

    // Check for milestone achievement
    _checkForMilestone();
  }

  void _checkForMilestone() {
    final currentCount = _completedDates.length;

    // Only show milestone if we're adding (not removing) a completion
    if (currentCount > _previousCompletedCount) {
      // Check if we've hit a milestone (every 10 days)
      if (currentCount % 10 == 0 && currentCount > 0) {
        _showMilestoneScreen(currentCount);
      }
    }

    _previousCompletedCount = currentCount;
  }

  void _showMilestoneScreen(int daysCompleted) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HabitMilestoneScreen(
          daysCompleted: daysCompleted,
          habitTitle: widget.habit.title,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  String _formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  bool _isDateCompleted(DateTime date) {
    return _completedDates.contains(_formatDateKey(date));
  }

  int get _completedDaysCount => _completedDates.length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.habit.title,
          style: GoogleFonts.blackHanSans(
            textStyle: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Responsive font size based on available height
          final responsiveFontSize = (constraints.maxHeight * 0.15).clamp(
            80.0,
            200.0,
          );

          return Column(
            children: [
              // Top section: Commitment count (flexible)
              Flexible(
                flex: 1,
                child: Container(
                  width: double.infinity,
                  color: colorScheme.surface,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$_completedDaysCount',
                              style: GoogleFonts.blackHanSans(
                                fontSize: responsiveFontSize,
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Days Committed',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom section: Calendar (flexible)
              Flexible(
                flex: 2,
                child: Container(
                  color: colorScheme.surface,
                  child: Column(
                    children: [
                      // Month navigation
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: () {
                                setState(() {
                                  _currentMonth = DateTime(
                                    _currentMonth.year,
                                    _currentMonth.month - 1,
                                  );
                                });
                              },
                            ),
                            Text(
                              _getMonthYearString(_currentMonth),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              onPressed: () {
                                setState(() {
                                  _currentMonth = DateTime(
                                    _currentMonth.year,
                                    _currentMonth.month + 1,
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                      ),

                      // Weekday headers
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children:
                              ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                                  .map(
                                    (day) => Expanded(
                                      child: Center(
                                        child: Text(
                                          day,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Calendar grid
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildCalendar(colorScheme, theme),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCalendar(ColorScheme colorScheme, ThemeData theme) {
    final daysInMonth = _getDaysInMonth(_currentMonth);
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final startingWeekday = firstDayOfMonth.weekday; // 1 = Monday, 7 = Sunday

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: daysInMonth + startingWeekday - 1,
      itemBuilder: (context, index) {
        // Empty cells before the first day
        if (index < startingWeekday - 1) {
          return const SizedBox.shrink();
        }

        final day = index - startingWeekday + 2;
        final date = DateTime(_currentMonth.year, _currentMonth.month, day);
        final isCompleted = _isDateCompleted(date);
        final isToday = _isToday(date);
        final isInDuration = _isInDurationRange(date);

        return GestureDetector(
          onTap: () => _toggleDate(date),
          child: Container(
            decoration: BoxDecoration(
              color: isCompleted
                  ? Colors.white
                  : isInDuration
                  ? colorScheme.primaryContainer.withOpacity(0.3)
                  : colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: isToday
                  ? Border.all(color: colorScheme.primary, width: 2)
                  : isInDuration
                  ? Border.all(
                      color: colorScheme.primary.withOpacity(0.5),
                      width: 1,
                    )
                  : null,
            ),
            child: Center(
              child: Text(
                '$day',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isCompleted
                      ? Colors.black
                      : isInDuration
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                  fontWeight: isToday || isInDuration
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  String _getMonthYearString(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isInDurationRange(DateTime date) {
    if (widget.habit.startDate == null || widget.habit.endDate == null) {
      return false;
    }

    final startDateTime = widget.habit.startDate!.toDate();
    final endDateTime = widget.habit.endDate!.toDate();

    final dateOnly = DateTime(date.year, date.month, date.day);
    final startOnly = DateTime(
      startDateTime.year,
      startDateTime.month,
      startDateTime.day,
    );
    final endOnly = DateTime(
      endDateTime.year,
      endDateTime.month,
      endDateTime.day,
    );

    return !dateOnly.isBefore(startOnly) && !dateOnly.isAfter(endOnly);
  }
}
