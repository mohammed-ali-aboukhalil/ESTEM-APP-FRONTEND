import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const pageTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
  );

  static const sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const body = TextStyle(color: AppColors.textPrimary, fontSize: 14);

  static const secondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
  );
}
