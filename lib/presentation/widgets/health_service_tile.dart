import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/health_service.dart';

class HealthServiceTile extends StatelessWidget {
  const HealthServiceTile({
    super.key,
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final HealthService service;
  final bool selected;
  final VoidCallback onTap;

  /// Local icons used while the SVG loads or when the icon server is down.
  static const _fallbackIcons = {
    'tooth': Icons.medical_services_outlined,
    'eye': Icons.visibility_outlined,
    'lungs': Icons.air_rounded,
    'ear': Icons.hearing_rounded,
  };

  /// Reads the tint from the icon URL (`?color=%23FF6B6B`), if present.
  static Color _colorFromUrl(String url) {
    final hex = Uri.tryParse(url)?.queryParameters['color']
        ?.replaceFirst('#', '');
    final value = hex == null || hex.length != 6
        ? null
        : int.tryParse('FF$hex', radix: 16);
    return value == null ? AppColors.primary : Color(value);
  }

  Widget _fallbackIcon() => Icon(
    _fallbackIcons[service.id] ?? Icons.medical_services_outlined,
    color: _colorFromUrl(service.iconUrl),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${service.name} doctors filter',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryLight : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: service.iconUrl.isEmpty
                  ? _fallbackIcon()
                  : SvgPicture.network(
                      service.iconUrl,
                      placeholderBuilder: (_) => _fallbackIcon(),
                      errorBuilder: (_, _, _) => _fallbackIcon(),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              service.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
