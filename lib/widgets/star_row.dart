import 'package:flutter/material.dart';

import 'sunset_background.dart';

/// 3 üzerinden yıldız gösterimi.
class StarRow extends StatelessWidget {
  final int stars;
  final double size;
  final Color emptyColor;

  const StarRow({
    super.key,
    required this.stars,
    this.size = 18,
    this.emptyColor = AppColors.starEmptyOnBg,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final filled = i < stars;
        return Icon(
          filled ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: filled ? AppColors.star : emptyColor,
        );
      }),
    );
  }
}
