import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/brew_recipe.dart';

class CustomBrewTimerWidget extends StatefulWidget {
  const CustomBrewTimerWidget({super.key, required this.recipe});

  final BrewRecipe recipe;

  @override
  State<CustomBrewTimerWidget> createState() => _CustomBrewTimerWidgetState();
}

class _CustomBrewTimerWidgetState extends State<CustomBrewTimerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: Duration(seconds: widget.recipe.totalSeconds),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {});
          }
        });
  }

  @override
  void didUpdateWidget(covariant CustomBrewTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipe.id != widget.recipe.id) {
      _controller.stop();
      _controller.duration = Duration(seconds: widget.recipe.totalSeconds);
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatSeconds(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _currentStageLabel(int elapsedSeconds) {
    if (_controller.isCompleted) return 'Ready to Serve';
    if (elapsedSeconds == 0 && !_controller.isAnimating) {
      return widget.recipe.stages.first.label;
    }
    for (final stage in widget.recipe.stages) {
      if (elapsedSeconds >= stage.startSecond &&
          elapsedSeconds <= stage.endSecond) {
        return stage.label;
      }
    }
    return widget.recipe.stages.last.label;
  }

  void _toggleStartPause() {
    if (_controller.isAnimating) {
      _controller.stop();
    } else {
      if (_controller.isCompleted) {
        _controller.reset();
      }
      _controller.forward();
    }
    setState(() {});
  }

  void _reset() {
    _controller.stop();
    _controller.reset();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.creamSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warmSandBorder),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progress = _controller.value;
              final total = widget.recipe.totalSeconds;
              final elapsed = (progress * total).round();
              final remaining = (total - elapsed).clamp(0, total);
              final stageLabel = _currentStageLabel(elapsed);

              return SizedBox(
                width: 220,
                height: 220,
                child: CustomPaint(
                  painter: _BrewTimerPainter(progress: progress),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatSeconds(remaining),
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.espressoDark,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentGold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            stageLabel,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.espressoDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _toggleStartPause,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryEspresso,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                icon: Icon(
                  _controller.isAnimating
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(_controller.isAnimating ? 'Pause' : 'Start'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.espressoDark,
                  side: const BorderSide(color: AppColors.warmSandBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrewTimerPainter extends CustomPainter {
  const _BrewTimerPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 14;
    const strokeWidth = 12.0;

    final trackPaint = Paint()
      ..color = AppColors.warmSandBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final tickPaint = Paint()
      ..color = AppColors.mutedUmber.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 24; i++) {
      final angle = (i * 2 * math.pi / 24) - math.pi / 2;
      final inner = Offset(
        center.dx + (radius - 16) * math.cos(angle),
        center.dy + (radius - 16) * math.sin(angle),
      );
      final outer = Offset(
        center.dx + (radius - 10) * math.cos(angle),
        center.dy + (radius - 10) * math.sin(angle),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    if (progress > 0) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

      final arcPaint = Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [
            AppColors.primaryEspresso,
            AppColors.terracotta,
            AppColors.accentGold,
          ],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, arcPaint);

      final tipAngle = -math.pi / 2 + sweepAngle;
      final tipCenter = Offset(
        center.dx + radius * math.cos(tipAngle),
        center.dy + radius * math.sin(tipAngle),
      );
      final tipPaint = Paint()..color = AppColors.accentGold;
      canvas.drawCircle(tipCenter, 7, tipPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BrewTimerPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
