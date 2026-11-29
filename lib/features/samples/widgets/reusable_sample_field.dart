import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

class ReusableSampleField extends StatelessWidget {
  final String label;
  final String initialValue;
  final bool isEditable;
  final IconData icon;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final String? suffixText;
  final String? helperText;
  final int maxLines;

  const ReusableSampleField({
    super.key,
    required this.label,
    required this.initialValue,
    this.isEditable = false,
    required this.icon,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.suffixText,
    this.helperText,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isEditable ? Colors.white : AppColors.brandSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEditable
              ? AppColors.brandTeal.withAlpha(90)
              : AppColors.cardBorderLight,
          width: isEditable ? 1.4 : 1.0,
        ),
        boxShadow: isEditable
            ? const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label and Mode Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 15,
                      color: isEditable
                          ? AppColors.brandTeal
                          : AppColors.brandMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isEditable
                              ? AppColors.brandDark
                              : AppColors.brandMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isEditable
                      ? AppColors.brandTeal.withAlpha(20)
                      : Colors.black12,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isEditable ? 'Editable' : 'View Only',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isEditable
                        ? AppColors.brandTeal
                        : AppColors.brandMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Field content: TextField if editable, Text widget if view-only
          if (isEditable)
            TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              maxLines: maxLines,
              validator: validator,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.brandDark,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                border: InputBorder.none,
                suffixText: suffixText,
                suffixStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandMuted,
                ),
                helperText: helperText,
                helperStyle: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.brandLightMuted,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    initialValue,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                if (suffixText != null)
                  Text(
                    suffixText!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.brandMuted,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
