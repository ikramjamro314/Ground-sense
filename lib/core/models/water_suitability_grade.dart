import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum SuitabilityTier {
  excellent,
  good,
  marginal,
  unsuitable;

  String get label {
    switch (this) {
      case SuitabilityTier.excellent:
        return 'Excellent';
      case SuitabilityTier.good:
        return 'Good';
      case SuitabilityTier.marginal:
        return 'Marginal';
      case SuitabilityTier.unsuitable:
        return 'Unsuitable';
    }
  }

  String get suitabilityPercentText {
    switch (this) {
      case SuitabilityTier.excellent:
        return '100% (Highly Suitable)';
      case SuitabilityTier.good:
        return '75% – 90% (Suitable)';
      case SuitabilityTier.marginal:
        return '40% – 60% (Borderline)';
      case SuitabilityTier.unsuitable:
        return '0% (Hazardous)';
    }
  }

  Color get color {
    switch (this) {
      case SuitabilityTier.excellent:
        return const Color(0xFF059669); // Emerald Green
      case SuitabilityTier.good:
        return AppColors.brandTeal; // Brand Teal
      case SuitabilityTier.marginal:
        return const Color(0xFFF59E0B); // Amber / Orange
      case SuitabilityTier.unsuitable:
        return const Color(0xFFEF4444); // Red
    }
  }

  Color get backgroundColor {
    switch (this) {
      case SuitabilityTier.excellent:
        return const Color(0xFFECFDF5);
      case SuitabilityTier.good:
        return const Color(0xFFE6F4EA);
      case SuitabilityTier.marginal:
        return const Color(0xFFFEF3C7);
      case SuitabilityTier.unsuitable:
        return const Color(0xFFFEE2E2);
    }
  }

  String get cropAdvice {
    switch (this) {
      case SuitabilityTier.excellent:
        return 'Ideal for all crops, fruits, vegetables, wheat, and pulses with optimal yields.';
      case SuitabilityTier.good:
        return 'Suitable for major crops: wheat, cotton, maize, sugarcane, and orchards.';
      case SuitabilityTier.marginal:
        return 'Restricted to salt-tolerant crops (cotton, barley, date palm). Soil gypsum & drainage required.';
      case SuitabilityTier.unsuitable:
        return 'Hazardous for direct irrigation. High risk of soil salinization and crop root burning. Requires water blending or treatment.';
    }
  }
}

class WaterSuitabilityGrade {
  final SuitabilityTier tier;
  final double tds;
  final double ph;
  final String advice;

  const WaterSuitabilityGrade({
    required this.tier,
    required this.tds,
    required this.ph,
    required this.advice,
  });

  String get label => tier.label;
  String get percentText => tier.suitabilityPercentText;
  Color get color => tier.color;
  Color get backgroundColor => tier.backgroundColor;
}
