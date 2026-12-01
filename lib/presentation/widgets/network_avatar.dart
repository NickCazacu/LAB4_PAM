import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Rounded network image with a loading placeholder and an initials fallback
/// when the image cannot be downloaded.
class NetworkAvatar extends StatelessWidget {
  const NetworkAvatar({
    super.key,
    required this.url,
    required this.fallbackText,
    this.size = 48,
    this.borderRadius,
  });

  final String url;
  final String fallbackText;
  final double size;

  /// `null` renders a circle.
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius ?? size / 2);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox.square(
        dimension: size,
        child: url.isEmpty
            ? _fallback()
            : Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _placeholder(),
                errorBuilder: (_, _, _) => _fallback(),
              ),
      ),
    );
  }

  Widget _placeholder() => const ColoredBox(color: AppColors.primaryLight);

  Widget _fallback() {
    final initials = fallbackText
        .replaceFirst(RegExp(r'^dr\.?\s*', caseSensitive: false), '')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return ColoredBox(
      color: AppColors.primaryLight,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.32,
          ),
        ),
      ),
    );
  }
}
