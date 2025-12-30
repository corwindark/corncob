import 'dart:math';
import 'package:flutter/material.dart';

/// A beautifully animated checkbox with burst effect on completion
class AnimatedCheckbox extends StatefulWidget {
  final bool isChecked;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final double size;

  const AnimatedCheckbox({
    super.key,
    required this.isChecked,
    required this.onChanged,
    this.activeColor,
    this.size = 28,
  });

  @override
  State<AnimatedCheckbox> createState() => _AnimatedCheckboxState();
}

class _AnimatedCheckboxState extends State<AnimatedCheckbox>
    with TickerProviderStateMixin {
  late AnimationController _checkController;
  late AnimationController _burstController;
  late Animation<double> _checkAnimation;
  late Animation<double> _burstAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _checkController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _burstController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeOutBack,
    );

    _burstAnimation = CurvedAnimation(
      parent: _burstController,
      curve: Curves.easeOut,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeInOut,
    ));

    if (widget.isChecked) {
      _checkController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(AnimatedCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isChecked != oldWidget.isChecked) {
      if (widget.isChecked) {
        _checkController.forward();
        _burstController.forward(from: 0);
      } else {
        _checkController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _checkController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.activeColor ?? Theme.of(context).primaryColor;
    final size = widget.size;

    return GestureDetector(
      onTap: () => widget.onChanged(!widget.isChecked),
      child: SizedBox(
        width: size * 2,
        height: size * 2,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Burst particles
            AnimatedBuilder(
              animation: _burstAnimation,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(size * 2, size * 2),
                  painter: BurstPainter(
                    progress: _burstAnimation.value,
                    color: activeColor,
                  ),
                );
              },
            ),
            // Checkbox
            ScaleTransition(
              scale: _scaleAnimation,
              child: AnimatedBuilder(
                animation: _checkAnimation,
                builder: (context, child) {
                  return Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: widget.isChecked
                          ? activeColor.withValues(alpha: _checkAnimation.value)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: widget.isChecked
                            ? activeColor
                            : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Opacity(
                        opacity: _checkAnimation.value,
                        child: Icon(
                          Icons.check,
                          size: size * 0.7,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the burst effect
class BurstPainter extends CustomPainter {
  final double progress;
  final Color color;
  static const int particleCount = 8;

  BurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0 || progress == 1) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final paint = Paint()
      ..color = color.withValues(alpha: 1 - progress)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < particleCount; i++) {
      final angle = (2 * pi * i) / particleCount;
      final radius = maxRadius * progress * 0.8;
      final particleSize = 4.0 * (1 - progress);

      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);

      canvas.drawCircle(Offset(x, y), particleSize, paint);
    }
  }

  @override
  bool shouldRepaint(covariant BurstPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

