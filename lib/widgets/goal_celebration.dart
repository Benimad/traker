import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/models/goal_model.dart';

/// Full-screen confetti + congratulations dialog shown when a savings
/// goal reaches 100%.
Future<void> showGoalCelebration(BuildContext context, GoalModel goal) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _GoalCelebrationDialog(goal: goal),
  );
}

class _GoalCelebrationDialog extends StatefulWidget {
  final GoalModel goal;

  const _GoalCelebrationDialog({required this.goal});

  @override
  State<_GoalCelebrationDialog> createState() => _GoalCelebrationDialogState();
}

class _GoalCelebrationDialogState extends State<_GoalCelebrationDialog> {
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 2))
      ..play();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        AlertDialog(
          title: const Text('Goal reached!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: widget.goal.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(widget.goal.icon,
                    size: 40, color: widget.goal.color),
              ),
              const SizedBox(height: 16),
              Text(
                'Congratulations — you completed "${widget.goal.name}"!',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Awesome!'),
            ),
          ],
        ),
        ConfettiWidget(
          confettiController: _confetti,
          blastDirection: math.pi / 2,
          blastDirectionality: BlastDirectionality.explosive,
          emissionFrequency: 0.05,
          numberOfParticles: 24,
          maxBlastForce: 24,
          minBlastForce: 8,
          gravity: 0.25,
          colors: const [
            AppColors.primary,
            AppColors.secondary,
            AppColors.success,
            AppColors.warning,
            AppColors.expense,
          ],
        ),
      ],
    );
  }
}
