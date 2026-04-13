import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/owner_management_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/common_widgets.dart';

class AddOwnerView extends GetView<OwnerManagementController> {
  const AddOwnerView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GradientAppBar(title: 'Add Co-Owner'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.admin_panel_settings_rounded,
                        color: Colors.white, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Adding a Co-Owner',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14)),
                          SizedBox(height: 4),
                          Text(
                              'Co-owners have full access to manage all building features.',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),
              const SizedBox(height: 24),

              // Avatar picker
              GestureDetector(
                onTap: () => controller.pickImage(),
                child: Obx(() => Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        controller.selectedImage.value != null
                            ? CircleAvatar(
                                radius: 52,
                                backgroundImage:
                                    FileImage(controller.selectedImage.value!),
                              )
                            : CircleAvatar(
                                radius: 52,
                                backgroundColor:
                                    AppTheme.primary.withValues(alpha: 0.1),
                                child: const Icon(Icons.person_rounded,
                                    size: 48, color: AppTheme.primary),
                              ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                              color: AppTheme.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 16, color: Colors.white),
                        ),
                      ],
                    )),
              ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
              const SizedBox(height: 8),
              const Text('Tap to add photo (optional)',
                  style:
                      TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 28),

              AppTextField(
                controller: controller.nameController,
                label: 'Full Name',
                hint: 'Enter owner name',
                prefixIcon: Icons.person_outline_rounded,
                validator: controller.validateName,
              ).animate().slideY(begin: 0.2).fadeIn(delay: 100.ms),
              const SizedBox(height: 16),

              AppTextField(
                controller: controller.emailController,
                label: 'Email Address',
                hint: 'owner@example.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: controller.validateEmail,
              ).animate().slideY(begin: 0.2).fadeIn(delay: 150.ms),
              const SizedBox(height: 16),

              AppTextField(
                controller: controller.phoneController,
                label: 'Phone Number',
                hint: '+91 9999999999',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: controller.validatePhone,
              ).animate().slideY(begin: 0.2).fadeIn(delay: 200.ms),
              const SizedBox(height: 16),

              Obx(() => AppTextField(
                    controller: controller.passwordController,
                    label: 'Password',
                    hint: 'Min 6 characters',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: !controller.isPasswordVisible.value,
                    validator: controller.validatePassword,
                    suffix: IconButton(
                      icon: Icon(
                        controller.isPasswordVisible.value
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: AppTheme.primary.withValues(alpha: 0.6),
                      ),
                      onPressed: () => controller.isPasswordVisible.value =
                          !controller.isPasswordVisible.value,
                    ),
                  )).animate().slideY(begin: 0.2).fadeIn(delay: 250.ms),

              const SizedBox(height: 32),

              Obx(() => GradientButton(
                    label: 'Add Co-Owner',
                    isLoading: controller.isSubmitting.value,
                    onPressed: controller.isSubmitting.value
                        ? null
                        : controller.addOwner,
                    icon: Icons.admin_panel_settings_rounded,
                  )).animate().slideY(begin: 0.3).fadeIn(delay: 300.ms),
            ],
          ),
        ),
      ),
    );
  }
}
