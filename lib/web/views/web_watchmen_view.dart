import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_models.dart';
import '../../modules/owner/controllers/watchman_management_controller.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';

class WebWatchmenView extends StatefulWidget {
  const WebWatchmenView({super.key});

  @override
  State<WebWatchmenView> createState() => _WebWatchmenViewState();
}

class _WebWatchmenViewState extends State<WebWatchmenView> {
  final _search = TextEditingController();
  String _query = '';

  WatchmanManagementController get _ctrl =>
      Get.find<WatchmanManagementController>();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Toolbar ──────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search watchmen by name, email or phone…',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppTheme.textSecondary, size: 20),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppTheme.divider)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppTheme.divider)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppTheme.primary, width: 1.5)),
                  ),
                  onChanged: (v) => setState(() => _query = v.toLowerCase()),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.addWatchman),
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Add Watchman'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Table ─────────────────────────────────────────────────────────
          Expanded(
            child: Obx(() {
              // Show loader while data is being fetched
              if (_ctrl.isLoading.value) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppTheme.primary),
                      SizedBox(height: 16),
                      Text('Loading watchmen…',
                          style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary)),
                    ],
                  ),
                );
              }

              final list = _ctrl.watchmen
                  .where((w) =>
                      _query.isEmpty ||
                      w.name.toLowerCase().contains(_query) ||
                      w.email.toLowerCase().contains(_query) ||
                      w.phone.contains(_query))
                  .toList();

              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline_rounded,
                          size: 56,
                          color: AppTheme.textSecondary
                              .withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      const Text('No watchmen found',
                          style: TextStyle(
                              fontSize: 15,
                              color: AppTheme.textSecondary)),
                    ],
                  ),
                );
              }

              // Single horizontal scroll wraps header + rows together
              // so they scroll in sync at narrow screen widths.
              return LayoutBuilder(
                builder: (context, constraints) {
                  // Table is at least 900px wide; expands to fill larger screens
                  final tableWidth =
                      constraints.maxWidth.clamp(900.0, double.infinity);

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: tableWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.divider),
                        ),
                        child: Column(
                          children: [
                            _tableHeader(),
                            Expanded(
                              child: ListView.separated(
                                itemCount: list.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(
                                        height: 1,
                                        color: AppTheme.divider),
                                itemBuilder: (_, i) =>
                                    _WatchmanRow(watchman: list[i]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(bottom: BorderSide(color: AppTheme.divider)),
      ),
      child: const Row(
        children: [
          SizedBox(width: 44),
          Expanded(
            flex: 3,
            child: Text('Name',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
          Expanded(
            flex: 4,
            child: Text('Email',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
          Expanded(
            flex: 2,
            child: Text('Phone',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
          Expanded(
            flex: 2,
            child: Text('Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
          SizedBox(
            width: 90,
            child: Text('Status',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
          SizedBox(
            width: 120,
            child: Text('Actions',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary))),
        ],
      ),
    );
  }
}

// ── Watchman Row ──────────────────────────────────────────────────────────────

class _WatchmanRow extends StatefulWidget {
  final UserModel watchman;
  const _WatchmanRow({required this.watchman});

  @override
  State<_WatchmanRow> createState() => _WatchmanRowState();
}

class _WatchmanRowState extends State<_WatchmanRow> {
  bool _showPass = false;

  WatchmanManagementController get _ctrl =>
      Get.find<WatchmanManagementController>();

  @override
  Widget build(BuildContext context) {
    final w = widget.watchman;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          // Avatar
          AppAvatar(
              imageUrl: w.profileImageUrl, initials: w.initials, radius: 18),
          const SizedBox(width: 8),

          // Name
          Expanded(
            flex: 3,
            child: Text(w.name,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary),
                overflow: TextOverflow.ellipsis),
          ),

          // Email
          Expanded(
            flex: 4,
            child: Text(w.email,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
                overflow: TextOverflow.ellipsis),
          ),

          // Phone
          Expanded(
            flex: 2,
            child: Text(w.phone,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
                overflow: TextOverflow.ellipsis),
          ),

          // Password
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    (w.tempPassword == null || w.tempPassword!.isEmpty)
                        ? 'Not set'
                        : (_showPass ? w.tempPassword! : '••••••••'),
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (w.tempPassword != null && w.tempPassword!.isNotEmpty)
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showPass = !_showPass),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        _showPass
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Status
          SizedBox(
            width: 90,
            child: StatusBadge(
              label: w.isActive ? 'Active' : 'Inactive',
              color: w.isActive ? AppTheme.success : AppTheme.error,
            ),
          ),

          // Actions
          SizedBox(
            width: 120,
            child: Row(
              children: [
                _actionBtn(Icons.edit_rounded, AppTheme.primary, () {
                  _ctrl.openEditSheet(w);
                  _showEditDialog(context, w);
                }),
                const SizedBox(width: 6),
                _actionBtn(
                  w.isActive
                      ? Icons.block_rounded
                      : Icons.check_circle_outline_rounded,
                  w.isActive ? AppTheme.warning : AppTheme.success,
                  () => _ctrl.toggleWatchmanStatus(w),
                ),
                const SizedBox(width: 6),
                _actionBtn(Icons.delete_outline_rounded, AppTheme.error,
                    () => _ctrl.deleteWatchman(w)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }

  void _showEditDialog(BuildContext context, UserModel watchman) {
    showDialog(
      context: context,
      builder: (_) => _WebEditWatchmanDialog(
          watchman: watchman, ctrl: _ctrl),
    );
  }
}

// ── Edit Dialog ───────────────────────────────────────────────────────────────

class _WebEditWatchmanDialog extends StatefulWidget {
  final UserModel watchman;
  final WatchmanManagementController ctrl;
  const _WebEditWatchmanDialog(
      {required this.watchman, required this.ctrl});

  @override
  State<_WebEditWatchmanDialog> createState() =>
      _WebEditWatchmanDialogState();
}

class _WebEditWatchmanDialogState extends State<_WebEditWatchmanDialog> {
  bool _showCurrent = false;
  bool _showNew = false;

  @override
  Widget build(BuildContext context) {
    final password = widget.watchman.tempPassword;

    return Dialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(28),
        child: Form(
          key: widget.ctrl.editFormKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.edit_rounded,
                        color: AppTheme.primary, size: 20),
                    const SizedBox(width: 10),
                    const Text('Edit Watchman',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.close_rounded,
                          color: AppTheme.textSecondary),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _infoRow(Icons.email_outlined,
                    'Email (cannot change)', widget.watchman.email),
                const SizedBox(height: 16),

                AppTextField(
                  controller: widget.ctrl.editNameController,
                  label: 'Full Name',
                  hint: 'Enter watchman name',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: widget.ctrl.validateName,
                ),
                const SizedBox(height: 14),

                AppTextField(
                  controller: widget.ctrl.editPhoneController,
                  label: 'Phone Number',
                  hint: '+91 9999999999',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: widget.ctrl.validatePhone,
                ),
                const SizedBox(height: 14),

                _passwordRow(
                  label: 'Current Login Password',
                  value: password,
                  show: _showCurrent,
                  onToggle: () =>
                      setState(() => _showCurrent = !_showCurrent),
                ),
                const SizedBox(height: 14),

                if (password != null && password.isNotEmpty)
                  AppTextField(
                    controller: widget.ctrl.editPasswordController,
                    label: 'New Password (optional)',
                    hint: 'Leave blank to keep current',
                    prefixIcon: Icons.lock_reset_rounded,
                    obscureText: !_showNew,
                    suffix: IconButton(
                      onPressed: () =>
                          setState(() => _showNew = !_showNew),
                      icon: Icon(
                        _showNew
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                    ),
                    validator: widget.ctrl.validateEditPassword,
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color:
                              AppTheme.warning.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: AppTheme.warning, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No stored credentials — ask watchman to reset via email.',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.warning),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    Obx(() => ElevatedButton(
                          onPressed: widget.ctrl.isEditing.value
                              ? null
                              : () async {
                                  await widget.ctrl.updateWatchman();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          child: widget.ctrl.isEditing.value
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Text('Save Changes'),
                        )),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 18),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 10, color: AppTheme.textSecondary)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _passwordRow(
      {required String label,
      required String? value,
      required bool show,
      required VoidCallback onToggle}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded,
              color: AppTheme.textSecondary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 10, color: AppTheme.textSecondary)),
                Text(
                  (value == null || value.isEmpty)
                      ? 'Not set'
                      : (show ? value : '••••••••'),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary),
                ),
              ],
            ),
          ),
          if (value != null && value.isNotEmpty)
            IconButton(
              onPressed: onToggle,
              icon: Icon(
                show
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: AppTheme.primary,
                size: 18,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}
