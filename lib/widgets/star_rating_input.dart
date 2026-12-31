import 'package:flutter/material.dart';

class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.maxRating = 5,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int maxRating;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxRating, (index) {
        final starValue = index + 1;
        final isSelected = starValue <= value;

        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Beri rating $starValue dari $maxRating bintang',
          child: IconButton(
            tooltip: '$starValue bintang',
            onPressed: () => onChanged(starValue),
            icon: Icon(
              isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 32,
              color: isSelected ? Colors.amber.shade700 : colorScheme.outline,
            ),
          ),
        );
      }),
    );
  }
}
