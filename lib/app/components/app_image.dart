import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A cached network image with a placeholder for missing or broken URLs.
class AppImage extends StatelessWidget {
  const AppImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.panel,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Paints this colour behind the photo and through its white background, so
  /// that the photo has no visible edges.
  final Color? panel;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Icon(
          Icons.shopping_basket_outlined,
          size: 32,
          color: panel == null ? Theme.of(context).hintColor : Colors.black38,
        ),
      ),
    );
    final background = panel;
    if (background != null) {
      return ColoredBox(
        color: background,
        child: url.isEmpty ? fallback : _buildPhoto(fallback),
      );
    }
    return url.isEmpty ? fallback : _buildPhoto(fallback);
  }

  Widget _buildPhoto(Widget fallback) => CachedNetworkImage(
    imageUrl: url,
    width: width,
    height: height,
    fit: fit,
    placeholder: (_, _) => SizedBox(width: width, height: height),
    errorWidget: (_, _, _) => fallback,
    color: panel,
    colorBlendMode: panel == null ? null : BlendMode.multiply,
  );
}
