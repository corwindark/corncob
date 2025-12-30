import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import '../models/recurrence.dart';

/// Provider for the database instance
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Provider for the currently selected date
final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Provider for tasks on the selected date
final tasksForDateProvider = FutureProvider<List<Task>>((ref) async {
  final db = ref.watch(databaseProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  return db.getTasksForDate(selectedDate);
});

/// Notifier for managing task operations
class TaskNotifier extends StateNotifier<AsyncValue<void>> {
  final AppDatabase _db;
  final Ref _ref;

  TaskNotifier(this._db, this._ref) : super(const AsyncValue.data(null));

  /// Create a new task
  Future<Task> createTask({
    required String title,
    String? notes,
    required DateTime date,
    RecurrenceType recurrence = RecurrenceType.none,
  }) async {
    state = const AsyncValue.loading();
    try {
      final task = await _db.createTask(
        title: title,
        notes: notes,
        date: date,
        recurrence: recurrence,
      );
      _invalidateTasks();
      state = const AsyncValue.data(null);
      return task;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Toggle task completion
  Future<Task> toggleCompletion(String taskId) async {
    final task = await _db.toggleTaskCompletion(taskId);
    _invalidateTasks();
    return task;
  }

  /// Update a single task only
  Future<void> updateTaskOnly({
    required String taskId,
    String? title,
    String? notes,
    DateTime? date,
    RecurrenceType? recurrence,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _db.updateTaskOnly(
        taskId: taskId,
        title: title,
        notes: notes,
        date: date,
        recurrence: recurrence,
      );
      _invalidateTasks();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Update this task and all following in the series
  Future<void> updateTaskAndFollowing({
    required String taskId,
    String? title,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _db.updateTaskAndFollowing(
        taskId: taskId,
        title: title,
        notes: notes,
      );
      _invalidateTasks();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Update all tasks in the series
  Future<void> updateAllInSeries({
    required String seriesId,
    String? title,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _db.updateAllInSeries(
        seriesId: seriesId,
        title: title,
        notes: notes,
      );
      _invalidateTasks();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Delete a single task
  Future<void> deleteTask(String taskId) async {
    await _db.deleteTask(taskId);
    _invalidateTasks();
  }

  /// Delete this task and all following in the series
  Future<void> deleteTaskAndFollowing(String taskId) async {
    await _db.deleteTaskAndFollowing(taskId);
    _invalidateTasks();
  }

  /// Delete all tasks in the series
  Future<void> deleteAllInSeries(String seriesId) async {
    await _db.deleteAllInSeries(seriesId);
    _invalidateTasks();
  }

  /// Get a task by ID
  Future<Task?> getTaskById(String taskId) {
    return _db.getTaskById(taskId);
  }

  void _invalidateTasks() {
    _ref.invalidate(tasksForDateProvider);
  }
}

/// Provider for task operations
final taskNotifierProvider =
    StateNotifierProvider<TaskNotifier, AsyncValue<void>>((ref) {
  final db = ref.watch(databaseProvider);
  return TaskNotifier(db, ref);
});
