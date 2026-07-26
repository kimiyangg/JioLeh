import 'package:flutter/material.dart';

import 'package:jio_leh/theme.dart';

class AppStarRating extends StatelessWidget {
  const AppStarRating({
    super.key,
    required this.rating,
    required this.size,
    this.onChanged,
  });

  final double rating;
  final double size;
  final ValueChanged<int>? onChanged;

  IconData _iconFor(int position) {
    if (rating >= position - 0.25) return Icons.star;
    if (rating >= position - 0.75) return Icons.star_half;
    return Icons.star_border;
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          if (onChanged == null)
            Icon(_iconFor(star), color: AppColors.star, size: size)
          else
            IconButton(
              onPressed: () => onChanged(star),
              icon: Icon(_iconFor(star), color: AppColors.star, size: size),
            ),
      ],
    );
  }
}
