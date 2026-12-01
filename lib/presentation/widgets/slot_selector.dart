import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/doctor_details.dart';
import 'section_header.dart';

/// Horizontal list of selectable chips (working hours, dates).
/// Slots for which [isEnabled] returns `false` (already booked) are greyed out.
class SlotSelector extends StatelessWidget {
  const SlotSelector({
    super.key,
    required this.title,
    required this.slots,
    required this.selectedId,
    required this.onSelected,
    this.isEnabled,
    this.showAll = true,
  });

  final String title;
  final List<Slot> slots;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final bool Function(Slot slot)? isEnabled;
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          trailing: showAll
              ? const Text(
                  'See all',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                )
              : null,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final slot in slots) _chip(slot)],
        ),
      ],
    );
  }

  Widget _chip(Slot slot) {
    final selected = slot.id == selectedId;
    final enabled = isEnabled?.call(slot) ?? true;
    return ChoiceChip(
      label: Text(slot.label),
      tooltip: enabled ? null : 'Already booked',
      selected: selected,
      onSelected: enabled ? (_) => onSelected(slot.id) : null,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      disabledColor: AppColors.background,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected
            ? Colors.white
            : enabled
            ? AppColors.textPrimary
            : AppColors.textSecondary,
        decoration: enabled ? null : TextDecoration.lineThrough,
      ),
    );
  }
}
