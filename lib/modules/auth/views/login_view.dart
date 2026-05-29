import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/common_widgets.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return _buildWebLayout(context);
    return _buildMobileLayout(context);
  }

  // ── Web layout: centered card on gradient background ──────────────────────
  Widget _buildWebLayout(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 40,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(32, 40, 32, 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: const Color(0xFFD4AF37), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/vaibhav_logo.png',
                        height: 56,
                        fit: BoxFit.contain,
                      ),
                    )
                        .animate()
                        .scale(duration: 600.ms, curve: Curves.elasticOut),
                    const SizedBox(height: 10),
                    Text('Smart Watchman Management',
                            style: TextStyle(
                                color: AppTheme.textSecondary
                                    .withValues(alpha: 0.8),
                                fontSize: 12,
                                letterSpacing: 0.3))
                        .animate()
                        .fadeIn(delay: 200.ms),
                    const SizedBox(height: 28),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: const Text('Welcome Back',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary))
                          .animate()
                          .slideX(begin: -0.2)
                          .fadeIn(),
                    ),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: const Text('Sign in to your owner dashboard',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary))
                          .animate()
                          .fadeIn(delay: 100.ms),
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: controller.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            controller: controller.emailController,
                            label: 'Email Address',
                            hint: 'you@example.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: controller.validateEmail,
                          ).animate().slideY(begin: 0.2).fadeIn(delay: 150.ms),
                          const SizedBox(height: 14),
                          Obx(() => AppTextField(
                                    controller:
                                        controller.passwordController,
                                    label: 'Password',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    obscureText:
                                        !controller.isPasswordVisible.value,
                                    validator: controller.validatePassword,
                                    suffix: IconButton(
                                      onPressed: controller
                                          .togglePasswordVisibility,
                                      icon: Icon(
                                        controller.isPasswordVisible.value
                                            ? Icons.visibility_off_rounded
                                            : Icons.visibility_rounded,
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ))
                              .animate()
                              .slideY(begin: 0.2)
                              .fadeIn(delay: 200.ms),
                          const SizedBox(height: 22),
                          Obx(() => GradientButton(
                                    label: 'Sign In',
                                    onPressed: controller.isLoading.value
                                        ? null
                                        : controller.login,
                                    isLoading: controller.isLoading.value,
                                    icon: Icons.login_rounded,
                                  ))
                              .animate()
                              .slideY(begin: 0.3)
                              .fadeIn(delay: 300.ms),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Mobile layout (original) ──────────────────────────────────────────────
  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: MediaQuery.of(context).size.height * 0.45,
            decoration:
                const BoxDecoration(gradient: AppTheme.primaryGradient),
            child: Align(
              alignment: Alignment.center,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 100),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFD4AF37), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/vaibhav_logo.png',
                          height: 60,
                          fit: BoxFit.contain,
                        ),
                      )
                          .animate()
                          .scale(
                              duration: 600.ms,
                              curve: Curves.elasticOut),
                      const SizedBox(height: 12),
                      Text('Smart Watchman Management',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                              letterSpacing: 0.3)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              child: Container(
                margin: EdgeInsets.only(
                    top: MediaQuery.of(context).size.height * 0.3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 36, 28, 40),
                  child: Form(
                    key: controller.formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Welcome Back',
                                style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary))
                            .animate()
                            .slideX(begin: -0.2)
                            .fadeIn(),
                        const SizedBox(height: 4),
                        const Text('Sign in to continue',
                                style: TextStyle(
                                    fontSize: 14,
                                    color: AppTheme.textSecondary))
                            .animate()
                            .fadeIn(delay: 100.ms),
                        const SizedBox(height: 32),
                        AppTextField(
                          controller: controller.emailController,
                          label: 'Email Address',
                          hint: 'you@example.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: controller.validateEmail,
                        )
                            .animate()
                            .slideY(begin: 0.2)
                            .fadeIn(delay: 150.ms),
                        const SizedBox(height: 16),
                        Obx(() => AppTextField(
                                  controller:
                                      controller.passwordController,
                                  label: 'Password',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  obscureText:
                                      !controller.isPasswordVisible.value,
                                  validator: controller.validatePassword,
                                  suffix: IconButton(
                                    onPressed: controller
                                        .togglePasswordVisibility,
                                    icon: Icon(
                                      controller.isPasswordVisible.value
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      color: AppTheme.primary
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ))
                            .animate()
                            .slideY(begin: 0.2)
                            .fadeIn(delay: 200.ms),
                        const SizedBox(height: 24),
                        Obx(() => GradientButton(
                                  label: 'Sign In',
                                  onPressed: controller.isLoading.value
                                      ? null
                                      : controller.login,
                                  isLoading: controller.isLoading.value,
                                  icon: Icons.login_rounded,
                                ))
                            .animate()
                            .slideY(begin: 0.3)
                            .fadeIn(delay: 300.ms),
                        const SizedBox(height: 24),
                        Center(
                          child: Text(
                            'Use your credentials provided by the\nbuilding owner to sign in.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary
                                    .withValues(alpha: 0.7)),
                          ),
                        ).animate().fadeIn(delay: 400.ms),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
