import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme/app_theme.dart';

class AppSnackbar {
  // On web the snackbar fills the full width by default.
  // Cap it so it stays centered and compact.
  static const double _maxWidth = 440;
  static const EdgeInsets _margin = kIsWeb
      ? EdgeInsets.symmetric(horizontal: 24, vertical: 16)
      : EdgeInsets.all(16);

  static void success(String title, String message) {
    Get.snackbar(
      title,
      message,
      backgroundColor: AppTheme.success,
      colorText: Colors.white,
      icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
      duration: const Duration(seconds: 3),
      margin: _margin,
      maxWidth: kIsWeb ? _maxWidth : null,
      borderRadius: 12,
      snackPosition: SnackPosition.TOP,
    );
  }

  static void error(String title, String message) {
    Get.snackbar(
      title,
      message,
      backgroundColor: AppTheme.error,
      colorText: Colors.white,
      icon: const Icon(Icons.error_rounded, color: Colors.white),
      duration: const Duration(seconds: 4),
      margin: _margin,
      maxWidth: kIsWeb ? _maxWidth : null,
      borderRadius: 12,
      snackPosition: SnackPosition.TOP,
    );
  }

  static void warning(String title, String message) {
    Get.snackbar(
      title,
      message,
      backgroundColor: AppTheme.warning,
      colorText: Colors.white,
      icon: const Icon(Icons.warning_rounded, color: Colors.white),
      duration: const Duration(seconds: 3),
      margin: _margin,
      maxWidth: kIsWeb ? _maxWidth : null,
      borderRadius: 12,
      snackPosition: SnackPosition.TOP,
    );
  }

  static void info(String title, String message) {
    Get.snackbar(
      title,
      message,
      backgroundColor: AppTheme.primary,
      colorText: Colors.white,
      icon: const Icon(Icons.info_rounded, color: Colors.white),
      duration: const Duration(seconds: 3),
      margin: _margin,
      maxWidth: kIsWeb ? _maxWidth : null,
      borderRadius: 12,
      snackPosition: SnackPosition.TOP,
    );
  }
}
