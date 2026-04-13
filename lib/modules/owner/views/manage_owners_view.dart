import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/owner_management_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/common_widgets.dart';

class ManageOwnersView extends GetView<OwnerManagementController> {
  const ManageOwnersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'Manage Owners',
        actions: [
          IconButton(
            onPressed: () => Get.toNamed(AppRoutes.addOwner),
            icon: const Icon(Icons.person_add_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AppTheme.primary, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Co-owners have full access to manage watchmen, QR codes, schedules and reports.',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Obx(() {
              if (controller.owners.isEmpty) {
                return EmptyState(
                  icon: Icons.admin_panel_settings_rounded,
                  title: 'No Co-Owners Yet',
                  subtitle: 'Add another owner to help manage this building',
                  actionLabel: 'Add Owner',
                  onAction: () => Get.toNamed(AppRoutes.addOwner),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: controller.owners.length,
                itemBuilder: (_, i) {
                  final owner = controller.owners[i];
                  return _OwnerCard(owner: owner)
                      .animate()
                      .slideX(begin: 0.1)
                      .fadeIn(delay: Duration(milliseconds: i * 60));
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.addOwner),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Add Owner',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Owner Card ────────────────────────────────────────────────────────
class _OwnerCard extends StatelessWidget {
  final UserModel owner;

  const _OwnerCard({required this.owner});

  OwnerManagementController get _ctrl => Get.find<OwnerManagementController>();

  bool get isCurrentUser => owner.uid == _ctrl.currentOwnerId;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser
              ? AppTheme.primary.withValues(alpha: 0.3)
              : AppTheme.divider,
          width: isCurrentUser ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
              color: isCurrentUser
                  ? AppTheme.primary.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                // Avatar
                Stack(
                  children: [
                    AppAvatar(
                      imageUrl: owner.profileImageUrl,
                      initials: owner.initials,
                      radius: 28,
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                    ),
                    // Crown icon for owner
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: AppTheme.warning,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star_rounded,
                            size: 10, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              owner.name,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (isCurrentUser)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('You',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w700)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(owner.email,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary),
                          overflow: TextOverflow.ellipsis),
                      Text(owner.phone,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),

                // Status badge
                StatusBadge(
                  label: owner.isActive ? 'Active' : 'Inactive',
                  color: owner.isActive ? AppTheme.success : AppTheme.error,
                  icon: owner.isActive ? Icons.circle : Icons.circle_outlined,
                ),
              ],
            ),
            if (!isCurrentUser) ...[
              const SizedBox(height: 12),
              // Action buttons
              Row(
                children: [
                  // Edit
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        _ctrl.openEditSheet(owner);
                        _showEditSheet(context, owner);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppTheme.primary.withValues(alpha: 0.2)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.edit_rounded,
                                size: 16, color: AppTheme.primary),
                            SizedBox(width: 6),
                            Text('Edit',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Toggle status
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _ctrl.toggleOwnerStatus(owner),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: owner.isActive
                              ? AppTheme.warning.withValues(alpha: 0.08)
                              : AppTheme.success.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: owner.isActive
                                  ? AppTheme.warning.withValues(alpha: 0.2)
                                  : AppTheme.success.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              owner.isActive
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 16,
                              color: owner.isActive
                                  ? AppTheme.warning
                                  : AppTheme.success,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              owner.isActive ? 'Deactivate' : 'Activate',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: owner.isActive
                                      ? AppTheme.warning
                                      : AppTheme.success,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Remove
                  GestureDetector(
                    onTap: () => _ctrl.removeOwner(owner),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: AppTheme.error.withValues(alpha: 0.2)),
                      ),
                      child: const Icon(Icons.person_remove_rounded,
                          size: 18, color: AppTheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context, UserModel owner) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditOwnerSheet(owner: owner),
    );
  }
}

// ── Edit Owner Sheet ──────────────────────────────────────────────────
class _EditOwnerSheet extends StatelessWidget {
  final UserModel owner;

  const _EditOwnerSheet({required this.owner});

  OwnerManagementController get _ctrl => Get.find<OwnerManagementController>();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _ctrl.editFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Row(
                children: [
                  const Icon(Icons.edit_rounded,
                      color: AppTheme.primary, size: 22),
                  const SizedBox(width: 10),
                  const Text('Edit Owner',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                          color: AppTheme.surface, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Profile photo
              Center(
                child: GestureDetector(
                  onTap: () => _ctrl.pickImage(isEdit: true),
                  child: Obx(() => Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          _ctrl.editSelectedImage.value != null
                              ? CircleAvatar(
                                  radius: 48,
                                  backgroundImage:
                                      FileImage(_ctrl.editSelectedImage.value!),
                                )
                              : owner.profileImageUrl != null
                                  ? CircleAvatar(
                                      radius: 48,
                                      backgroundImage:
                                          NetworkImage(owner.profileImageUrl!),
                                    )
                                  : CircleAvatar(
                                      radius: 48,
                                      backgroundColor:
                                          AppTheme.primary.withValues(alpha: 0.1),
                                      child: Text(
                                        owner.initials,
                                        style: const TextStyle(
                                            fontSize: 28,
                                            color: AppTheme.primary,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_rounded,
                                size: 14, color: Colors.white),
                          ),
                        ],
                      )),
                ),
              ),
              const SizedBox(height: 20),

              // Email read-only
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined,
                        color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Email (cannot change)',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                          Text(owner.email,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.lock_outline_rounded,
                        size: 16, color: AppTheme.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              AppTextField(
                controller: _ctrl.editNameController,
                label: 'Full Name',
                prefixIcon: Icons.person_outline_rounded,
                validator: _ctrl.validateName,
              ),
              const SizedBox(height: 14),

              AppTextField(
                controller: _ctrl.editPhoneController,
                label: 'Phone Number',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: _ctrl.validatePhone,
              ),
              const SizedBox(height: 14),

              Obx(() => AppTextField(
                    controller: _ctrl.editPasswordController,
                    label: 'New Password (optional)',
                    hint: 'Leave empty to keep current',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: !_ctrl.isEditPasswordVisible.value,
                    validator: _ctrl.validateEditPassword,
                    suffix: IconButton(
                      icon: Icon(
                        _ctrl.isEditPasswordVisible.value
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: AppTheme.primary.withValues(alpha: 0.6),
                      ),
                      onPressed: () => _ctrl.isEditPasswordVisible.value =
                          !_ctrl.isEditPasswordVisible.value,
                    ),
                  )),
              const SizedBox(height: 24),

              Obx(() => GradientButton(
                    label: 'Save Changes',
                    isLoading: _ctrl.isEditing.value,
                    onPressed: _ctrl.isEditing.value ? null : _ctrl.updateOwner,
                    icon: Icons.save_rounded,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
