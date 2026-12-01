import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../cubits/home/home_cubit.dart';

class SortButton extends StatelessWidget {
  const SortButton({super.key, required this.value, required this.onChanged});

  final DoctorSort value;
  final ValueChanged<DoctorSort> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<DoctorSort>(
      tooltip: 'Sort doctors',
      initialValue: value,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      itemBuilder: (context) => [
        for (final option in DoctorSort.values)
          CheckedPopupMenuItem(
            value: option,
            checked: option == value,
            child: Text(option.label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.swap_vert_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Text(
              value.label,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
