import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/widgets/groundsense_logo.dart';

class TopHomeHeader extends StatelessWidget {
  final VoidCallback? onRefresh;
  final VoidCallback? onSearch;
  final VoidCallback? onProfile;
  final VoidCallback? onBleTap;
  final bool isOperator;
  final bool isBleConnected;

  const TopHomeHeader({
    super.key,
    this.onRefresh,
    this.onSearch,
    this.onProfile,
    this.onBleTap,
    this.isOperator = false,
    this.isBleConnected = false,
  });

  @override
  Widget build(BuildContext context) {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Icon Actions Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left: GroundSense Logo + Refresh Button
            Row(
              children: [
                const GroundSenseLogo(
                  size: 40,
                  borderRadius: 13,
                ),
                const SizedBox(width: 10),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onRefresh,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.cardBorderLight,
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x06000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Right: Search Icon + Profile Avatar
            Row(
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onSearch,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.brandDark,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (isOperator) ...[
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onBleTap,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isBleConnected
                              ? AppColors.suitable.withAlpha(25)
                              : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isBleConnected
                                ? AppColors.suitable
                                : AppColors.cardBorderLight,
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x06000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          isBleConnected
                              ? Icons.bluetooth_connected_rounded
                              : Icons.bluetooth_rounded,
                          size: 20,
                          color: isBleConnected
                              ? AppColors.suitable
                              : AppColors.brandDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onProfile,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.brandSurface,
                          border: Border.all(
                            color: AppColors.brandTeal,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'OP',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandTeal,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Title
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'GroundSense',
              style: GoogleFonts.inter(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.brandDark,
                letterSpacing: -0.6,
                height: 1.1,
              ),
            ),
            Text(
              'Groundwater Quality Monitor',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.brandMuted,
                height: 1.3,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
