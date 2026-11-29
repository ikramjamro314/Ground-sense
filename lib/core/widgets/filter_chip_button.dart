import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// Reusable filter pill chip for toggling categories, status or sources.
class FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? selectedColor;
  final VoidCallback onTap;
  final IconData? icon;

  const FilterChipButton({
    super.key,
    required this.label,
    required this.isSelected,
    this.selectedColor,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = selectedColor ?? AppColors.brandDark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.cardBorderLight,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withAlpha(50),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : AppColors.brandMuted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.brandDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
