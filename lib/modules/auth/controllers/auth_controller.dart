import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:watchman_app/core/constants/app_constants.dart';
import 'package:watchman_app/data/services/auth_service.dart';
import 'package:watchman_app/routes/app_routes.dart';

import '../../../widgets/app_snackbar.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final RxBool isPasswordVisible = false.obs;
  final RxBool isLoading = false.obs;

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() =>
      isPasswordVisible.value = !isPasswordVisible.value;

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      await _authService.signIn(emailController.text, passwordController.text);

      final user = _authService.currentUser.value;
      if (user == null) {
        AppSnackbar.error('Login Failed', 'User profile not found');
        return;
      }

      if (!user.isActive) {
        await _authService.signOut();
        AppSnackbar.error('Account Disabled',
            'Your account has been disabled. Contact the owner.');
        return;
      }

      AppSnackbar.success('Welcome back!', 'Hello, ${user.name}');

      if (user.role == AppConstants.roleOwner) {
        Get.offAllNamed(kIsWeb ? AppRoutes.web : AppRoutes.ownerDashboard);
      } else {
        Get.offAllNamed(AppRoutes.watchmanDashboard);
      }
    } catch (e) {
      AppSnackbar.error('Login Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> forgotPassword() async {
    if (emailController.text.isEmpty) {
      AppSnackbar.warning(
          'Enter Email', 'Please enter your email address first');
      return;
    }
    try {
      await _authService.sendPasswordReset(emailController.text);
      AppSnackbar.success(
          'Email Sent', 'Password reset link sent to ${emailController.text}');
    } catch (e) {
      AppSnackbar.error('Failed', 'Could not send reset email');
    }
  }

  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!GetUtils.isEmail(value)) return 'Enter a valid email';
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }
}
