import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';

class HabitMilestoneScreen extends StatefulWidget {
  final int daysCompleted;
  final String habitTitle;

  const HabitMilestoneScreen({
    Key? key,
    required this.daysCompleted,
    required this.habitTitle,
  }) : super(key: key);

  @override
  State<HabitMilestoneScreen> createState() => _HabitMilestoneScreenState();
}

class _HabitMilestoneScreenState extends State<HabitMilestoneScreen>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 5),
    );
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _confettiController.play();
    _animationController.forward();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String _getMilestoneMessage() {
    if (widget.daysCompleted >= 100) {
      return "Legendary! You're unstoppable! 🔥";
    } else if (widget.daysCompleted >= 50) {
      return "Incredible dedication! Keep it up! 💪";
    } else if (widget.daysCompleted >= 30) {
      return "One month strong! Amazing! 🌟";
    } else if (widget.daysCompleted >= 20) {
      return "Great progress! You're building discipline! 🚀";
    } else if (widget.daysCompleted >= 10) {
      return "First milestone achieved! 🎯";
    }
    return "Keep going! 💯";
  }

  String _getEncouragementMessage() {
    if (widget.daysCompleted >= 100) {
      return "You've proven that consistency is your superpower. The sky is the limit!";
    } else if (widget.daysCompleted >= 50) {
      return "You're halfway to 100! Your commitment is truly inspiring.";
    } else if (widget.daysCompleted >= 30) {
      return "They say it takes 30 days to build a habit. You've done it!";
    } else if (widget.daysCompleted >= 20) {
      return "Your consistency is paying off. Keep the momentum going!";
    } else if (widget.daysCompleted >= 10) {
      return "The first 10 days are the hardest. You've proven you can do this!";
    }
    return "Every day counts. You're doing great!";
  }

  IconData _getMilestoneIcon() {
    if (widget.daysCompleted >= 100) {
      return Icons.emoji_events;
    } else if (widget.daysCompleted >= 50) {
      return Icons.military_tech;
    } else if (widget.daysCompleted >= 30) {
      return Icons.workspace_premium;
    } else if (widget.daysCompleted >= 20) {
      return Icons.star_rounded;
    } else {
      return Icons.celebration_rounded;
    }
  }

  Color _getMilestoneColor() {
    if (widget.daysCompleted >= 100) {
      return const Color(0xFFFFD700); // Gold
    } else if (widget.daysCompleted >= 50) {
      return const Color(0xFFC0C0C0); // Silver
    } else if (widget.daysCompleted >= 30) {
      return const Color(0xFFCD7F32); // Bronze
    } else {
      return Colors.amber;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorScheme.primaryContainer,
                  colorScheme.secondaryContainer,
                  colorScheme.tertiaryContainer,
                ],
              ),
            ),
          ),

          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.red,
                Colors.blue,
                Colors.green,
                Colors.yellow,
                Colors.purple,
                Colors.orange,
                Colors.pink,
              ],
            ),
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 40),

                // Close button
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: IconButton(
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onPrimaryContainer,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Trophy/Award Icon
                            ScaleTransition(
                              scale: _scaleAnimation,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: _getMilestoneColor(),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _getMilestoneColor().withOpacity(
                                        0.5,
                                      ),
                                      blurRadius: 30,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _getMilestoneIcon(),
                                  size: 60,
                                  color: Colors.white,
                                ),
                              ),
                            ),

                            const SizedBox(height: 40),

                            // Congratulations text
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Text(
                                'Congratulations!',
                                style: GoogleFonts.blackHanSans(
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Days completed
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${widget.daysCompleted} Days',
                                      style: GoogleFonts.blackHanSans(
                                        fontSize: 56,
                                        fontWeight: FontWeight.bold,
                                        color: _getMilestoneColor(),
                                      ),
                                    ),
                                    TextSpan(
                                      text: '\nof ',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            color: colorScheme
                                                .onPrimaryContainer
                                                .withOpacity(0.8),
                                          ),
                                    ),
                                    TextSpan(
                                      text: widget.habitTitle,
                                      style: GoogleFonts.blackHanSans(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Milestone message
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  _getMilestoneMessage(),
                                  style: GoogleFonts.blackHanSans(
                                    fontSize: 24,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Encouragement message
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                ),
                                child: Text(
                                  _getEncouragementMessage(),
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: colorScheme.onPrimaryContainer
                                        .withOpacity(0.9),
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            const SizedBox(height: 40),

                            // Continue button
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: ElevatedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _getMilestoneColor(),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 48,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  elevation: 8,
                                ),
                                child: Text(
                                  'Keep Going!',
                                  style: GoogleFonts.blackHanSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Next milestone preview
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Text(
                                'Next milestone: ${_getNextMilestone(widget.daysCompleted)} days',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer
                                      .withOpacity(0.7),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _getNextMilestone(int current) {
    final milestones = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 150, 200, 365];
    for (final milestone in milestones) {
      if (milestone > current) {
        return milestone;
      }
    }
    return ((current ~/ 100) + 1) * 100;
  }
}
