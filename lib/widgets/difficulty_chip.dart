import 'package:flutter/material.dart';

import '../game/level_config.dart';

String difficultyLabel(Difficulty d) => switch (d) {
      Difficulty.easy => 'Kolay',
      Difficulty.medium => 'Orta',
      Difficulty.hard => 'Zor',
      Difficulty.expert => 'Uzman',
      Difficulty.legend => 'Efsane',
    };

Color difficultyColor(Difficulty d) => switch (d) {
      Difficulty.easy => const Color(0xFF3DBE6C),
      Difficulty.medium => const Color(0xFF3D9BF5),
      Difficulty.hard => const Color(0xFFFF9330),
      Difficulty.expert => const Color(0xFFE8455B),
      Difficulty.legend => const Color(0xFF8E44EC),
    };

/// Renkli zorluk etiketi (Kolay, Orta, Zor, Uzman).
class DifficultyChip extends StatelessWidget {
  final Difficulty difficulty;
  final bool small;

  const DifficultyChip({super.key, required this.difficulty, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(difficulty);
    return Container(
      padding: small
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(color, Colors.black, 0.25)!,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        difficultyLabel(difficulty),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: small ? 11 : 15,
        ),
      ),
    );
  }
}
