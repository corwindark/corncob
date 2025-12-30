import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../database/database.dart';
import 'animated_checkbox.dart';

/// A task list tile with animated checkbox and strikethrough
class TaskTile extends StatefulWidget {
  final Task task;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleComplete;
  final Color accentColor;

  const TaskTile({
    super.key,
    required this.task,
    required this.onTap,
    required this.onToggleComplete,
    required this.accentColor,
  });

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _strikeController;
  late Animation<double> _strikeAnimation;

  @override
  void initState() {
    super.initState();
    _strikeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _strikeAnimation = CurvedAnimation(
      parent: _strikeController,
      curve: Curves.easeInOut,
    );

    if (widget.task.isCompleted) {
      _strikeController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(TaskTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.task.isCompleted != oldWidget.task.isCompleted) {
      if (widget.task.isCompleted) {
        _strikeController.forward();
      } else {
        _strikeController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _strikeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              AnimatedCheckbox(
                isChecked: widget.task.isCompleted,
                onChanged: widget.onToggleComplete,
                activeColor: widget.accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedBuilder(
                  animation: _strikeAnimation,
                  builder: (context, child) {
                    return Stack(
                      children: [
                        Text(
                          widget.task.title,
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: Color.lerp(
                              Colors.grey.shade800,
                              Colors.grey.shade500,
                              _strikeAnimation.value,
                            ),
                          ),
                        ),
                        // Strikethrough line
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return Container(
                                  height: 2,
                                  width:
                                      constraints.maxWidth * _strikeAnimation.value,
                                  decoration: BoxDecoration(
                                    color: widget.accentColor.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (widget.task.isRecurring)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.repeat,
                    size: 18,
                    color: Colors.grey.shade500,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
