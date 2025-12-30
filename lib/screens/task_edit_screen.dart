import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../database/database.dart';
import '../models/recurrence.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../widgets/series_edit_dialog.dart';

/// Screen for creating or editing a task
class TaskEditScreen extends ConsumerStatefulWidget {
  final Task? task;
  final DateTime? initialDate;

  const TaskEditScreen({
    super.key,
    this.task,
    this.initialDate,
  });

  bool get isEditing => task != null;

  @override
  ConsumerState<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends ConsumerState<TaskEditScreen> {
  static const accentColor = Color(0xFFE07A5F);
  static const backgroundColor = Color(0xFFFAF8F5);

  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late DateTime _selectedDate;
  late RecurrenceType _recurrence;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _notesController = TextEditingController(text: widget.task?.notes ?? '');
    _selectedDate = widget.task?.date ??
        widget.initialDate ??
        DateTime.now();
    _recurrence = widget.task?.recurrence ?? RecurrenceType.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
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
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter a task title',
            style: GoogleFonts.nunito(),
          ),
          backgroundColor: Colors.red.shade400,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final notifier = ref.read(taskNotifierProvider.notifier);

      if (widget.isEditing) {
        // Editing existing task
        final task = widget.task!;

        if (task.isRecurring) {
          // Show series edit dialog
          final option = await showSeriesEditDialog(context);
          if (option == null) {
            setState(() => _isSaving = false);
            return;
          }

          switch (option) {
            case SeriesEditOption.thisOnly:
              await notifier.updateTaskOnly(
                taskId: task.id,
                title: title,
                notes: _notesController.text.trim(),
                date: _selectedDate,
                recurrence: _recurrence,
              );
              break;
            case SeriesEditOption.thisAndFollowing:
              await notifier.updateTaskAndFollowing(
                taskId: task.id,
                title: title,
                notes: _notesController.text.trim(),
              );
              break;
            case SeriesEditOption.allInSeries:
              await notifier.updateAllInSeries(
                seriesId: task.seriesId!,
                title: title,
                notes: _notesController.text.trim(),
              );
              break;
          }
        } else {
          // Non-recurring task - just update
          await notifier.updateTaskOnly(
            taskId: task.id,
            title: title,
            notes: _notesController.text.trim(),
            date: _selectedDate,
            recurrence: _recurrence,
          );
        }
      } else {
        // Creating new task
        await notifier.createTask(
          title: title,
          notes: _notesController.text.trim(),
          date: _selectedDate,
          recurrence: _recurrence,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving task: $e'),
            backgroundColor: Colors.red.shade400,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteTask() async {
    final task = widget.task;
    if (task == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete Task',
          style: GoogleFonts.quicksand(fontWeight: FontWeight.bold),
        ),
        content: Text(
          task.isRecurring
              ? 'This is a recurring task. How would you like to delete it?'
              : 'Are you sure you want to delete this task?',
          style: GoogleFonts.nunito(),
        ),
        actions: task.isRecurring
            ? [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.nunito(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await ref
                        .read(taskNotifierProvider.notifier)
                        .deleteTask(task.id);
                    if (mounted) Navigator.pop(context);
                  },
                  child: Text(
                    'This Only',
                    style: GoogleFonts.nunito(color: accentColor),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await ref
                        .read(taskNotifierProvider.notifier)
                        .deleteTaskAndFollowing(task.id);
                    if (mounted) Navigator.pop(context);
                  },
                  child: Text(
                    'This & Following',
                    style: GoogleFonts.nunito(color: accentColor),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await ref
                        .read(taskNotifierProvider.notifier)
                        .deleteAllInSeries(task.seriesId!);
                    if (mounted) Navigator.pop(context);
                  },
                  child: Text(
                    'All',
                    style: GoogleFonts.nunito(color: Colors.red),
                  ),
                ),
              ]
            : [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.nunito(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    'Delete',
                    style: GoogleFonts.nunito(color: Colors.red),
                  ),
                ),
              ],
      ),
    );

    if (confirmed == true) {
      await ref.read(taskNotifierProvider.notifier).deleteTask(task.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.grey),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isEditing ? 'Edit Task' : 'New Task',
          style: GoogleFonts.quicksand(
            color: Colors.grey.shade800,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (widget.isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
              onPressed: _deleteTask,
            ),
          TextButton(
            onPressed: _isSaving ? null : _saveTask,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentColor,
                    ),
                  )
                : Text(
                    'Save',
                    style: GoogleFonts.nunito(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title field
            TextField(
              controller: _titleController,
              style: GoogleFonts.nunito(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
              decoration: InputDecoration(
                hintText: 'Task title',
                hintStyle: GoogleFonts.nunito(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade400,
                ),
                border: InputBorder.none,
              ),
              autofocus: !widget.isEditing,
            ),

            const SizedBox(height: 24),

            // Date selector
            _buildSettingTile(
              icon: Icons.calendar_today,
              label: 'Date',
              value: DateFormat('EEE, MMM d, yyyy').format(_selectedDate),
              onTap: _selectDate,
            ),

            const SizedBox(height: 12),

            // Recurrence selector
            _buildSettingTile(
              icon: Icons.repeat,
              label: 'Repeat',
              value: _recurrence.displayName,
              onTap: _showRecurrencePicker,
            ),

            const SizedBox(height: 24),

            // Notes field
            Text(
              'Notes',
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: _notesController,
                maxLines: 5,
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  color: Colors.grey.shade700,
                ),
                decoration: InputDecoration(
                  hintText: 'Add notes...',
                  hintStyle: GoogleFonts.nunito(
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Icon(icon, color: accentColor, size: 22),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    Text(
                      value,
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRecurrencePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Repeat',
                  style: GoogleFonts.quicksand(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              ...RecurrenceType.values.map((type) {
                final isSelected = _recurrence == type;
                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected ? accentColor : Colors.grey.shade400,
                  ),
                  title: Text(
                    type.displayName,
                    style: GoogleFonts.nunito(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      color:
                          isSelected ? accentColor : Colors.grey.shade700,
                    ),
                  ),
                  onTap: () {
                    setState(() => _recurrence = type);
                    Navigator.pop(context);
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
