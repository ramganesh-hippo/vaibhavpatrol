import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/watchman_management_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/common_widgets.dart';

class ManageWatchmenView extends GetView<WatchmanManagementController> {
  const ManageWatchmenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'Manage Security',
        actions: [
          IconButton(
            onPressed: () => Get.toNamed(AppRoutes.addWatchman),
            icon: const Icon(Icons.person_add_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.watchmen.isEmpty) {
          return EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No  Yet',
            subtitle: 'Add your first watchman to get started',
            actionLabel: 'Add Watchman',
            onAction: () => Get.toNamed(AppRoutes.addWatchman),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: controller.watchmen.length,
          itemBuilder: (_, i) {
            final w = controller.watchmen[i];
            return _WatchmanCard(watchman: w)
                .animate()
                .slideX(begin: 0.1)
                .fadeIn(delay: Duration(milliseconds: i * 60));
          },
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.addWatchman),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Add Watchman',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Watchman Card ─────────────────────────────────────────────────────
class _WatchmanCard extends StatelessWidget {
  final UserModel watchman;

  const _WatchmanCard({required this.watchman});

  WatchmanManagementController get _ctrl =>
      Get.find<WatchmanManagementController>();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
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
                AppAvatar(
                  imageUrl: watchman.profileImageUrl,
                  initials: watchman.initials,
                  radius: 28,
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
                              watchman.name,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: watchman.isActive ? 'Active' : 'Inactive',
                            color: watchman.isActive
                                ? AppTheme.success
                                : AppTheme.error,
                            icon: watchman.isActive
                                ? Icons.circle
                                : Icons.circle_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(watchman.email,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary),
                          overflow: TextOverflow.ellipsis),
                      Text(watchman.phone,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),

                // More menu
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded,
                      color: AppTheme.textSecondary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    final ctrl = Get.find<WatchmanManagementController>();
                    if (val == 'edit') {
                      ctrl.openEditSheet(watchman);
                      _showEditSheet(context, watchman);
                    } else if (val == 'toggle') {
                      ctrl.toggleWatchmanStatus(watchman);
                    } else if (val == 'delete') {
                      ctrl.deleteWatchman(watchman);
                    } else if (val == 'detail') {
                      Get.toNamed(AppRoutes.watchmanDetail,
                          arguments: watchman);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                        value: 'detail',
                        child: Row(children: [
                          Icon(Icons.info_outline_rounded,
                              size: 18, color: AppTheme.textSecondary),
                          SizedBox(width: 8),
                          Text('View Details')
                        ])),
                    const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [
                          Icon(Icons.edit_rounded,
                              size: 18, color: AppTheme.primary),
                          SizedBox(width: 8),
                          Text('Edit',
                              style: TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600))
                        ])),
                    PopupMenuItem(
                        value: 'toggle',
                        child: Row(children: [
                          Icon(
                              watchman.isActive
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                              color: watchman.isActive
                                  ? AppTheme.warning
                                  : AppTheme.success),
                          const SizedBox(width: 8),
                          Text(watchman.isActive ? 'Deactivate' : 'Activate')
                        ])),
                    const PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppTheme.error),
                          SizedBox(width: 8),
                          Text('Remove',
                              style: TextStyle(color: AppTheme.error))
                        ])),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Action Buttons Row ──────────────────────────
            Row(
              children: [
                // Edit button
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _ctrl.openEditSheet(watchman);
                      _showEditSheet(context, watchman);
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

                // Toggle status button
                Expanded(
                  child: GestureDetector(
                    onTap: () => _ctrl.toggleWatchmanStatus(watchman),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: watchman.isActive
                            ? AppTheme.warning.withValues(alpha: 0.08)
                            : AppTheme.success.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: watchman.isActive
                                ? AppTheme.warning.withValues(alpha: 0.2)
                                : AppTheme.success.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            watchman.isActive
                                ? Icons.block_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                            color: watchman.isActive
                                ? AppTheme.warning
                                : AppTheme.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            watchman.isActive ? 'Deactivate' : 'Activate',
                            style: TextStyle(
                                fontSize: 13,
                                color: watchman.isActive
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

                // Delete button
                GestureDetector(
                  onTap: () => _ctrl.deleteWatchman(watchman),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppTheme.error.withValues(alpha: 0.2)),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: AppTheme.error),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context, UserModel watchman) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditWatchmanSheet(watchman: watchman),
    );
  }
}

// ── Edit Watchman Bottom Sheet ────────────────────────────────────────
class _EditWatchmanSheet extends StatefulWidget {
  final UserModel watchman;
  const _EditWatchmanSheet({required this.watchman});

  @override
  State<_EditWatchmanSheet> createState() => _EditWatchmanSheetState();
}

class _EditWatchmanSheetState extends State<_EditWatchmanSheet> {
  bool _showPassword = false;
  bool _showNewPassword = false;

  WatchmanManagementController get _ctrl =>
      Get.find<WatchmanManagementController>();

  @override
  Widget build(BuildContext context) {
    final password = widget.watchman.tempPassword;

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
                  const Text('Edit Watchman',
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
                        color: AppTheme.surface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Profile Photo ─────────────────────────────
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
                              : widget.watchman.profileImageUrl != null
                                  ? CircleAvatar(
                                      radius: 48,
                                      backgroundImage: NetworkImage(
                                          widget.watchman.profileImageUrl!),
                                    )
                                  : CircleAvatar(
                                      radius: 48,
                                      backgroundColor: AppTheme.primary
                                          .withValues(alpha: 0.1),
                                      child: Text(
                                        widget.watchman.initials,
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
              const SizedBox(height: 6),
              const Center(
                child: Text('Tap to change photo',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ),
              const SizedBox(height: 20),

              // ── Email (read-only) ─────────────────────────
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
                          Text(widget.watchman.email,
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

              // ── Name ──────────────────────────────────────
              AppTextField(
                controller: _ctrl.editNameController,
                label: 'Full Name',
                hint: 'Enter watchman name',
                prefixIcon: Icons.person_outline_rounded,
                validator: _ctrl.validateName,
              ),
              const SizedBox(height: 14),

              // ── Phone ─────────────────────────────────────
              AppTextField(
                controller: _ctrl.editPhoneController,
                label: 'Phone Number',
                hint: '+91 9999999999',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: _ctrl.validatePhone,
              ),
              const SizedBox(height: 14),

              // ── Current Password (read-only, show/hide) ───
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
                    const Icon(Icons.lock_outline_rounded,
                        color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Login Password',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                          Text(
                            (password == null || password.isEmpty)
                                ? 'Not set'
                                : (_showPassword ? password : '••••••••'),
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary),
                          ),
                        ],
                      ),
                    ),
                    if (password != null && password.isNotEmpty)
                      IconButton(
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: AppTheme.primary,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── New Password ──────────────────────────────
              if (password == null || password.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppTheme.warning.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: AppTheme.warning, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Password not stored — cannot update. Ask watchman to reset via email.',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.warning),
                        ),
                      ),
                    ],
                  ),
                )
              else
                AppTextField(
                  controller: _ctrl.editPasswordController,
                  label: 'New Password (optional)',
                  hint: 'Leave blank to keep current',
                  prefixIcon: Icons.lock_reset_rounded,
                  obscureText: !_showNewPassword,
                  suffix: IconButton(
                    onPressed: () =>
                        setState(() => _showNewPassword = !_showNewPassword),
                    icon: Icon(
                      _showNewPassword
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                  ),
                  validator: _ctrl.validateEditPassword,
                ),
              const SizedBox(height: 24),

              // ── Save Button ───────────────────────────────
              Obx(() => GradientButton(
                    label: 'Save Changes',
                    isLoading: _ctrl.isEditing.value,
                    onPressed:
                        _ctrl.isEditing.value ? null : _ctrl.updateWatchman,
                    icon: Icons.save_rounded,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
