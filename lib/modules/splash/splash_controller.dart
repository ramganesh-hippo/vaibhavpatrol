import 'package:flutter/foundation.dart';
// lib/modules/splash/splash_controller.dart
import 'package:get/get.dart';
import 'package:watchman_app/core/constants/app_constants.dart';
import 'package:watchman_app/data/services/auth_service.dart';
import 'package:watchman_app/routes/app_routes.dart';

class SplashController extends GetxController {
  final AuthService _authService = Get.find();

  @override
  void onInit() {
    super.onInit();
    debugPrint('🚀 SplashController onInit called');
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(seconds: 2));

    debugPrint('👤 isLoggedIn: ${_authService.isLoggedIn}');
    debugPrint('👤 currentUser: ${_authService.currentUser.value?.name}');
    debugPrint('👤 role: ${_authService.currentUser.value?.role}');
    debugPrint('👤 buildingId: ${_authService.currentUser.value?.buildingId}');

    if (_authService.isLoggedIn && _authService.currentUser.value != null) {
      final role = _authService.currentUser.value!.role;
      if (role == AppConstants.roleOwner) {
        debugPrint('➡️ Going to Owner Dashboard');
        Get.offAllNamed(kIsWeb ? AppRoutes.web : AppRoutes.ownerDashboard);
      } else {
        debugPrint('➡️ Going to Watchman Dashboard');
        Get.offAllNamed(AppRoutes.watchmanDashboard);
      }
    } else {
      debugPrint('➡️ Going to Login');
      Get.offAllNamed(AppRoutes.login);
    }
  }
}
