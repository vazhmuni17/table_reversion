import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';

class RatingStarsWidget extends StatelessWidget {
  final double rating;
  final ValueChanged<double>? onRatingChanged;
  final double starSize;
  final bool isInteractive;

  const RatingStarsWidget({
    super.key,
    required this.rating,
    this.onRatingChanged,
    this.starSize = 28.0,
    this.isInteractive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        final isFilled = rating >= starValue;

        return GestureDetector(
          onTap: isInteractive && onRatingChanged != null
              ? () => onRatingChanged!(starValue.toDouble())
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3.0),
            child: Icon(
              isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: starSize,
              color: isFilled
                  ? AppColors.gold
                  : AppColors.warmGrayBorder.withValues(alpha: 0.8),
            ),
          ),
        );
      }),
    );
  }
}

class CategoryRatingRow extends StatelessWidget {
  final String categoryName;
  final IconData? icon;
  final double rating;
  final ValueChanged<double> onRatingChanged;

  const CategoryRatingRow({
    super.key,
    required this.categoryName,
    this.icon,
    required this.rating,
    required this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: AppColors.goldDeep),
                const SizedBox(width: 8),
              ],
              Text(
                categoryName,
                style: TextStyle(
                  fontFamily: 'BookEatSans',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: dark ? Colors.white70 : const Color(0xFF4A4D54),
                ),
              ),
            ],
          ),
          RatingStarsWidget(
            rating: rating,
            starSize: 22,
            onRatingChanged: onRatingChanged,
          ),
        ],
      ),
    );
  }
}
