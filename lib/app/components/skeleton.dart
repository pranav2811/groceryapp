import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// A pulsing block that stands in for content while it loads.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height, this.radius = 14});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Theme.of(context).dividerColor,
          borderRadius: BorderRadius.circular(radius),
        ),
      )
      .animate(onPlay: (controller) => controller.repeat(reverse: true))
      .fade(begin: 1, end: 0.45, duration: 700.ms);
}

class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    super.key,
    required this.count,
    required this.delegate,
    this.padding = EdgeInsets.zero,
  });

  final int count;
  final SliverGridDelegate delegate;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    primary: false,
    physics: const NeverScrollableScrollPhysics(),
    padding: padding,
    gridDelegate: delegate,
    itemCount: count,
    itemBuilder: (_, _) => const Skeleton(radius: 18),
  );
}
