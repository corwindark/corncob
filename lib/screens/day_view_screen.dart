import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../database/database.dart';
import '../providers/task_provider.dart';
import '../widgets/day_navigator.dart';
import '../widgets/task_tile.dart';
import 'task_edit_screen.dart';

/// Main screen showing tasks for a single day
class DayViewScreen extends ConsumerStatefulWidget {
  const DayViewScreen({super.key});

  @override
  ConsumerState<DayViewScreen> createState() => _DayViewScreenState();
}

class _DayViewScreenState extends ConsumerState<DayViewScreen> {
  // Warm coral accent color
  static const accentColor = Color(0xFFE07A5F);
  // Cream background
  static const backgroundColor = Color(0xFFFAF8F5);

  void _goToPreviousDay() {
    final current = ref.read(selectedDateProvider);
    ref.read(selectedDateProvider.notifier).state =
        current.subtract(const Duration(days: 1));
  }

  void _goToNextDay() {
    final current = ref.read(selectedDateProvider);
    ref.read(selectedDateProvider.notifier).state =
        current.add(const Duration(days: 1));
  }

  Future<void> _showDatePicker() async {
    final current = ref.read(selectedDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: accentColor,
              onPrimary: Colors.white,
              surface: backgroundColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = picked;
    }
  }

  void _navigateToCreateTask() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskEditScreen(
          initialDate: ref.read(selectedDateProvider),
        ),
      ),
    );
  }

  void _navigateToEditTask(Task task) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskEditScreen(task: task),
      ),
    );
  }

  Future<void> _toggleTaskCompletion(Task task) async {
    await ref.read(taskNotifierProvider.notifier).toggleCompletion(task.id);
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final tasksAsync = ref.watch(tasksForDateProvider);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: GestureDetector(
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity != null) {
              if (details.primaryVelocity! > 0) {
                _goToPreviousDay();
              } else if (details.primaryVelocity! < 0) {
                _goToNextDay();
              }
            }
          },
          child: Column(
            children: [
              // Day navigation header
              DayNavigator(
                selectedDate: selectedDate,
                onPreviousDay: _goToPreviousDay,
                onNextDay: _goToNextDay,
                onDateTap: _showDatePicker,
                accentColor: accentColor,
              ),

              // Divider
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Divider(color: Colors.grey.shade300, height: 1),
              ),

              // Task list
              Expanded(
                child: tasksAsync.when(
                  data: (tasks) => _buildTaskList(tasks),
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: accentColor),
                  ),
                  error: (error, stack) => Center(
                    child: Text(
                      'Error loading tasks: $error',
                      style: GoogleFonts.nunito(color: Colors.red),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreateTask,
        backgroundColor: accentColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildTaskList(List<Task> tasks) {
    if (tasks.isEmpty) {
      return GestureDetector(
        onTap: _navigateToCreateTask,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'No tasks for this day',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap anywhere to add a task',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return TaskTile(
          task: task,
          onTap: () => _navigateToEditTask(task),
          onToggleComplete: (_) => _toggleTaskCompletion(task),
          accentColor: accentColor,
        );
      },
    );
  }
}
