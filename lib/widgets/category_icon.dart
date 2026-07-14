import 'package:flutter/material.dart';
import 'package:pocketflow/models/category_model.dart';

/// Rounded colored badge showing a category's icon.
class CategoryIcon extends StatelessWidget {
  final CategoryModel? category;
  final double size;

  const CategoryIcon({super.key, required this.category, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final color = category?.color ?? Theme.of(context).colorScheme.primary;
    final icon = category?.icon ?? Icons.category_rounded;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}
