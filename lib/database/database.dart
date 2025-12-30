import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/recurrence.dart';

part 'database.g.dart';

/// Database table for tasks
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 500)();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get date => dateTime()();
  TextColumn get seriesId => text().nullable()();
  IntColumn get recurrence => intEnum<RecurrenceType>()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Tasks])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static const _uuid = Uuid();

  // ==================== QUERY METHODS ====================

  /// Get all tasks for a specific date
  Future<List<Task>> getTasksForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final query = select(tasks)
      ..where((t) => t.date.isBiggerOrEqualValue(startOfDay))
      ..where((t) => t.date.isSmallerThanValue(endOfDay))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);

    return query.get();
  }

  /// Get a single task by ID
  Future<Task?> getTaskById(String id) async {
    final query = select(tasks)..where((t) => t.id.equals(id));
    return query.getSingleOrNull();
  }

  /// Get all tasks in a series
  Future<List<Task>> getTasksInSeries(String seriesId) async {
    final query = select(tasks)
      ..where((t) => t.seriesId.equals(seriesId))
      ..orderBy([(t) => OrderingTerm.asc(t.date)]);
    return query.get();
  }

  /// Get all tasks in a series from a specific date onwards
  Future<List<Task>> getTasksInSeriesFromDate(
    String seriesId,
    DateTime fromDate,
  ) async {
    final query = select(tasks)
      ..where((t) => t.seriesId.equals(seriesId))
      ..where((t) => t.date.isBiggerOrEqualValue(fromDate))
      ..orderBy([(t) => OrderingTerm.asc(t.date)]);
    return query.get();
  }

  // ==================== CREATE METHODS ====================

  /// Create a new task (optionally recurring)
  Future<Task> createTask({
    required String title,
    String? notes,
    required DateTime date,
    RecurrenceType recurrence = RecurrenceType.none,
    int numberOfOccurrences = 52, // Default: generate 1 year of occurrences
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    final seriesId = recurrence != RecurrenceType.none ? _uuid.v4() : null;
    final normalizedDate = DateTime(date.year, date.month, date.day);

    final task = Task(
      id: id,
      title: title,
      notes: notes,
      date: normalizedDate,
      seriesId: seriesId,
      recurrence: recurrence,
      isCompleted: false,
      createdAt: now,
      updatedAt: now,
    );

    await into(tasks).insert(task);

    // If recurring, create future occurrences
    if (recurrence != RecurrenceType.none && seriesId != null) {
      await _createRecurringInstances(task, seriesId, numberOfOccurrences - 1);
    }

    return task;
  }

  /// Create recurring task instances
  Future<void> _createRecurringInstances(
    Task baseTask,
    String seriesId,
    int count,
  ) async {
    DateTime currentDate = baseTask.date;

    for (int i = 0; i < count; i++) {
      final nextDate = baseTask.recurrence.getNextOccurrence(currentDate);
      if (nextDate == null) break;

      currentDate = nextDate;
      final now = DateTime.now();

      final newTask = Task(
        id: _uuid.v4(),
        title: baseTask.title,
        notes: baseTask.notes,
        date: currentDate,
        seriesId: seriesId,
        recurrence: baseTask.recurrence,
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      );

      await into(tasks).insert(newTask);
    }
  }

  // ==================== UPDATE METHODS ====================

  /// Toggle task completion status
  Future<Task> toggleTaskCompletion(String taskId) async {
    final task = await getTaskById(taskId);
    if (task == null) throw Exception('Task not found');

    final updated = task.copyWith(
      isCompleted: !task.isCompleted,
      updatedAt: DateTime.now(),
    );

    await (update(tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        isCompleted: Value(updated.isCompleted),
        updatedAt: Value(updated.updatedAt),
      ),
    );

    return updated;
  }

  /// Update a single task instance only
  Future<Task> updateTaskOnly({
    required String taskId,
    String? title,
    String? notes,
    DateTime? date,
    RecurrenceType? recurrence,
  }) async {
    final task = await getTaskById(taskId);
    if (task == null) throw Exception('Task not found');

    // If changing recurrence to none, detach from series
    final newSeriesId =
        (recurrence == RecurrenceType.none) ? null : task.seriesId;

    final now = DateTime.now();
    final companion = TasksCompanion(
      title: title != null ? Value(title) : const Value.absent(),
      notes: notes != null ? Value(notes) : const Value.absent(),
      date: date != null ? Value(date) : const Value.absent(),
      recurrence: recurrence != null ? Value(recurrence) : const Value.absent(),
      seriesId: recurrence == RecurrenceType.none
          ? const Value(null)
          : const Value.absent(),
      updatedAt: Value(now),
    );

    await (update(tasks)..where((t) => t.id.equals(taskId))).write(companion);

    return task.copyWith(
      title: title,
      notes: notes != null ? Value(notes) : const Value.absent(),
      date: date,
      recurrence: recurrence,
      seriesId: newSeriesId != null ? Value(newSeriesId) : Value(null),
      updatedAt: now,
    );
  }

  /// Update this task and all following in the series
  Future<void> updateTaskAndFollowing({
    required String taskId,
    String? title,
    String? notes,
  }) async {
    final task = await getTaskById(taskId);
    if (task == null || task.seriesId == null) return;

    final tasksToUpdate =
        await getTasksInSeriesFromDate(task.seriesId!, task.date);
    final now = DateTime.now();

    for (final t in tasksToUpdate) {
      final companion = TasksCompanion(
        title: title != null ? Value(title) : const Value.absent(),
        notes: notes != null ? Value(notes) : const Value.absent(),
        updatedAt: Value(now),
      );
      await (update(tasks)..where((tbl) => tbl.id.equals(t.id)))
          .write(companion);
    }
  }

  /// Update all tasks in the series
  Future<void> updateAllInSeries({
    required String seriesId,
    String? title,
    String? notes,
  }) async {
    final tasksToUpdate = await getTasksInSeries(seriesId);
    final now = DateTime.now();

    for (final t in tasksToUpdate) {
      final companion = TasksCompanion(
        title: title != null ? Value(title) : const Value.absent(),
        notes: notes != null ? Value(notes) : const Value.absent(),
        updatedAt: Value(now),
      );
      await (update(tasks)..where((tbl) => tbl.id.equals(t.id)))
          .write(companion);
    }
  }

  // ==================== DELETE METHODS ====================

  /// Delete a single task
  Future<void> deleteTask(String taskId) async {
    await (delete(tasks)..where((t) => t.id.equals(taskId))).go();
  }

  /// Delete this task and all following in the series
  Future<void> deleteTaskAndFollowing(String taskId) async {
    final task = await getTaskById(taskId);
    if (task == null || task.seriesId == null) {
      await deleteTask(taskId);
      return;
    }

    await (delete(tasks)
          ..where((t) => t.seriesId.equals(task.seriesId!))
          ..where((t) => t.date.isBiggerOrEqualValue(task.date)))
        .go();
  }

  /// Delete all tasks in the series
  Future<void> deleteAllInSeries(String seriesId) async {
    await (delete(tasks)..where((t) => t.seriesId.equals(seriesId))).go();
  }
}

/// Extension to check if a task is recurring
extension TaskExtension on Task {
  bool get isRecurring => seriesId != null && recurrence != RecurrenceType.none;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'corncob.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
