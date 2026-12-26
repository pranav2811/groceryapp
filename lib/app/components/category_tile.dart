import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../config/theme/app_theme.dart';
import '../data/models/category.dart';
import '../routes/app_routes.dart';
import 'app_image.dart';
import 'skeleton.dart';

class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.index});

  final Category category;

  /// Position in the list, which picks the background colour.
  final int index;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => Get.toNamed<void>(Routes.products, arguments: category.name),
    child: Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AppImage(
              category.imageUrl,
              width: double.infinity,
              height: double.infinity,
              panel: AppColors.tint(index),
            ),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(32),
          child: Text(
            category.name,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    this.columns = 4,
    this.embedded = false,
  });

  final List<Category> categories;
  final int columns;

  /// True inside another scroll view.
  final bool embedded;

  static SliverGridDelegate delegate(BuildContext context, int columns) =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent:
            (columns > 3 ? 78 : 108) +
            MediaQuery.textScalerOf(context).scale(38),
      );

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: embedded,
    primary: embedded ? false : null,
    physics:
        embedded
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
    padding: embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
    gridDelegate: delegate(context, columns),
    itemCount: categories.length,
    itemBuilder: (_, i) => CategoryTile(category: categories[i], index: i),
  );
}

class CategoryGridSkeleton extends StatelessWidget {
  const CategoryGridSkeleton({
    super.key,
    required this.count,
    required this.columns,
    this.padding = EdgeInsets.zero,
  });

  final int count;
  final int columns;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SkeletonGrid(
    count: count,
    delegate: CategoryGrid.delegate(context, columns),
    padding: padding,
  );
}

/// A large card with the name on it, for the categories tab.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category, required this.index});

  final Category category;
  final int index;

  static SliverGridDelegate delegate(BuildContext context) =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 280,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 142 + MediaQuery.textScalerOf(context).scale(56),
      );

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.tint(index);
    return Material(
      color: tint,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            () => Get.toNamed<void>(Routes.products, arguments: category.name),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      category.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.onTint,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.onTint,
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AppImage(
                category.imageUrl,
                fit: BoxFit.contain,
                panel: tint,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
