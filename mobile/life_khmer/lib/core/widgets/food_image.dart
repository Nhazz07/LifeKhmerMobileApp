import 'package:flutter/material.dart';

import '../l10n/food_localization.dart';

class FoodImage extends StatelessWidget {
  const FoodImage({
    required this.foodName,
    super.key,
    this.width,
    this.height,
    this.borderRadius = 16,
    this.fit = BoxFit.cover,
  });

  final String foodName;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final assetPath = knownFoodAssetPath(foodName);
    final compact = height != null && height! < 56;
    final placeholder = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        Icons.restaurant_menu_rounded,
        color: theme.colorScheme.primary,
        size: compact ? 22 : 28,
      ),
    );
    if (assetPath == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
