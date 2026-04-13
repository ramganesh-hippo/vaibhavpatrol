import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/schedule_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/common_widgets.dart';

class ScheduleView extends GetView<ScheduleController> {
  const ScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'Patrol Schedules',
        actions: [
          IconButton(
            onPressed: () => _showCreateSheet(context),
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: Colors.white),
          ),
        ],
      ),
      body: Obx(() {
        if (!controller.isDataReady.value || controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.schedules.isEmpty) {
          return EmptyState(
            icon: Icons.schedule_rounded,
            title: 'No Schedules',
            subtitle: 'Create patrol schedules for your watchmen',
            actionLabel: 'Create Schedule',
            onAction: () => _showCreateSheet(context),
          );
        }
        return RefreshIndicator(
          onRefresh: controller.refreshWatchmen,
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: controller.schedules.length,
            itemBuilder: (_, i) {
              final s = controller.schedules[i];
              return _ScheduleCard(
                schedule: s,
                watchmanName: controller.getWatchmanName(s.watchmanId),
                controller: controller,
                onEdit: () => _showEditSheet(context, s),
                onDelete: () => controller.deleteSchedule(s.id),
              )
                  .animate()
                  .slideX(begin: 0.1)
                  .fadeIn(delay: Duration(milliseconds: i * 60));
            },
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateSheet(context),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('New Schedule',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  void _showCreateSheet(BuildContext context) {
    // Clear form before opening
    controller._clearForm();
    _openSheet(context, isEdit: false);
  }

  void _showEditSheet(BuildContext context, ScheduleModel schedule) async {
    await controller.openEditSchedule(schedule, context);
    if (!context.mounted) return;
    _openSheet(context, isEdit: true);
  }

  void _openSheet(BuildContext context, {required bool isEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // ✅ FIXED: isDismissible false so it won't accidentally close
      isDismissible: true,
      builder: (sheetCtx) {
        // ✅ FIXED: Pass sheet context to controller
        controller.setSheetContext(sheetCtx);
        return _ScheduleSheet(controller: controller, isEdit: isEdit);
      },
    );
  }
}

// ── Schedule Card ─────────────────────────────────────────────────────
class _ScheduleCard extends StatelessWidget {
  final ScheduleModel schedule;
  final String watchmanName;
  final ScheduleController controller;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ScheduleCard({
    required this.schedule,
    required this.watchmanName,
    required this.controller,
    required this.onEdit,
    required this.onDelete,
  });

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title + actions
            Row(
              children: [
                Expanded(
                  child: Text(schedule.title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                ),
                // ✅ Edit button
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        color: AppTheme.primary, size: 18),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppTheme.error, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Location badge
            if (schedule.locationName != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 14, color: AppTheme.accent),
                    const SizedBox(width: 4),
                    Text(schedule.locationName!,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accent)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Watchman badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: schedule.watchmanId != null
                    ? AppTheme.primary.withValues(alpha: 0.08)
                    : AppTheme.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    schedule.watchmanId != null
                        ? Icons.person_rounded
                        : Icons.people_rounded,
                    size: 14,
                    color: schedule.watchmanId != null
                        ? AppTheme.primary
                        : AppTheme.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(watchmanName,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: schedule.watchmanId != null
                              ? AppTheme.primary
                              : AppTheme.accent)),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Gate count
            if (schedule.hasSpecificQRCodes) ...[
              Row(children: [
                const Icon(Icons.qr_code_rounded,
                    size: 14, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text('${schedule.requiredScanCount} gates to scan',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary)),
              ]),
              const SizedBox(height: 8),
            ],

            // Days
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: schedule.weekdays
                  .map((d) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(d,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),

            // Time slots
            ...schedule.slots.map((slot) {
              final isActive = slot.isCurrentlyActive();
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.success.withValues(alpha: 0.08)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: isActive
                          ? AppTheme.success.withValues(alpha: 0.3)
                          : AppTheme.divider),
                ),
                child: Row(
                  children: [
                    Icon(
                      isActive
                          ? Icons.play_circle_rounded
                          : Icons.schedule_rounded,
                      size: 16,
                      color:
                          isActive ? AppTheme.success : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text('${slot.startTime} – ${slot.endTime}',
                        style: TextStyle(
                            fontSize: 13,
                            color: isActive
                                ? AppTheme.success
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (isActive)
                      const StatusBadge(
                          label: 'ACTIVE',
                          color: AppTheme.success,
                          icon: Icons.circle)
                    else
                      Text('±${slot.gracePeriodMinutes}min',
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.textSecondary)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ── Schedule Sheet ─────────────────────────────────────────────────────
class _ScheduleSheet extends StatelessWidget {
  final ScheduleController controller;
  final bool isEdit;

  const _ScheduleSheet({required this.controller, required this.isEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // ✅ Use context padding for keyboard avoidance
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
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

              Row(
                children: [
                  Text(
                    isEdit ? 'Edit Schedule' : 'Create Schedule',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary),
                  ),
                  const Spacer(),
                  // ✅ Close button
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                          color: AppTheme.surface, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded,
                          size: 20, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Title
              AppTextField(
                controller: controller.titleController,
                label: 'Schedule Title',
                hint: 'e.g. Night Patrol',
                prefixIcon: Icons.label_outline_rounded,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Watchman
              const Text('Assign To',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Obx(() => DropdownButtonFormField<UserModel?>(
                    initialValue: controller.selectedWatchman.value,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppTheme.divider)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppTheme.divider)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    hint: const Text('All Watchmen'),
                    items: [
                      const DropdownMenuItem<UserModel?>(
                          value: null,
                          child: Row(children: [
                            Icon(Icons.people_rounded,
                                size: 18, color: AppTheme.accent),
                            SizedBox(width: 8),
                            Text('All Watchmen')
                          ])),
                      ...controller.watchmen
                          .map((w) => DropdownMenuItem<UserModel?>(
                                value: w,
                                child: Row(children: [
                                  AppAvatar(
                                      imageUrl: w.profileImageUrl,
                                      initials: w.initials,
                                      radius: 14),
                                  const SizedBox(width: 8),
                                  Text(w.name),
                                ]),
                              )),
                    ],
                    onChanged: (v) => controller.selectedWatchman.value = v,
                  )),
              const SizedBox(height: 16),

              // Location
              const Text('Select Location',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Obx(() {
                if (controller.locations.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.warning_rounded,
                          color: AppTheme.warning, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No locations yet. Add locations in QR Code Manager first.',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ),
                    ]),
                  );
                }
                return DropdownButtonFormField<LocationModel?>(
                  initialValue: controller.selectedLocation.value,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.divider)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.divider)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                  hint: const Text('Select location'),
                  items: controller.locations
                      .map((loc) => DropdownMenuItem<LocationModel?>(
                            value: loc,
                            child: Row(children: [
                              const Icon(Icons.location_on_rounded,
                                  size: 18, color: AppTheme.accent),
                              const SizedBox(width: 8),
                              Text(loc.name),
                            ]),
                          ))
                      .toList(),
                  onChanged: (v) => controller.onLocationSelected(v),
                );
              }),
              const SizedBox(height: 16),

              // QR selection — appears after location selected
              Obx(() {
                if (controller.selectedLocation.value == null) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.qr_code_rounded,
                          color: AppTheme.primary, size: 16),
                      const SizedBox(width: 8),
                      const Text('Select Gates to Scan',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary)),
                      const Spacer(),
                      TextButton(
                        onPressed: controller.toggleSelectAllQR,
                        child: Text(
                          controller.selectAllQR.value
                              ? 'Deselect All'
                              : 'Select All',
                          style: const TextStyle(
                              color: AppTheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                    Text(
                      '${controller.selectedQRIds.length} of ${controller.locationQRCodes.length} selected',
                      style: TextStyle(
                          fontSize: 12,
                          color: controller.selectedQRIds.isEmpty
                              ? AppTheme.error
                              : AppTheme.success,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    if (controller.locationQRCodes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.warning.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'No QR codes for this location. Add QR codes in QR Manager.',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: AppTheme.divider),
                            borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          children: controller.locationQRCodes
                              .asMap()
                              .entries
                              .map((entry) {
                            final i = entry.key;
                            final qr = entry.value;
                            final isSelected =
                                controller.selectedQRIds.contains(qr.id);
                            final isFirst = i == 0;
                            final isLast =
                                i == controller.locationQRCodes.length - 1;

                            return Column(children: [
                              InkWell(
                                onTap: () =>
                                    controller.toggleQRSelection(qr.id),
                                borderRadius: BorderRadius.vertical(
                                  top: isFirst
                                      ? const Radius.circular(14)
                                      : Radius.zero,
                                  bottom: isLast
                                      ? const Radius.circular(14)
                                      : Radius.zero,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primary.withValues(alpha: 0.08)
                                        : Colors.white,
                                    borderRadius: BorderRadius.vertical(
                                      top: isFirst
                                          ? const Radius.circular(14)
                                          : Radius.zero,
                                      bottom: isLast
                                          ? const Radius.circular(14)
                                          : Radius.zero,
                                    ),
                                  ),
                                  child: Row(children: [
                                    Container(
                                      width: 26,
                                      height: 26,
                                      decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.primary
                                              : Colors.grey[200],
                                          shape: BoxShape.circle),
                                      child: Center(
                                          child: Text('${i + 1}',
                                              style: TextStyle(
                                                  color: isSelected
                                                      ? Colors.white
                                                      : Colors.grey[500],
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 11))),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(qr.position,
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                                color: isSelected
                                                    ? AppTheme.primary
                                                    : AppTheme.textPrimary)),
                                        if (qr.description != null &&
                                            qr.description!.isNotEmpty)
                                          Text(qr.description!,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      AppTheme.textSecondary)),
                                      ],
                                    )),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.primary
                                              : Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: isSelected
                                                  ? AppTheme.primary
                                                  : AppTheme.divider,
                                              width: 2)),
                                      child: isSelected
                                          ? const Icon(Icons.check_rounded,
                                              size: 12, color: Colors.white)
                                          : null,
                                    ),
                                  ]),
                                ),
                              ),
                              if (!isLast)
                                const Divider(
                                    height: 1, color: AppTheme.divider),
                            ]);
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                );
              }),

              // Days
              const Text('Active Days',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Obx(() => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: controller.allDays.map((day) {
                      final selected = controller.selectedDays.contains(day);
                      return FilterChip(
                        label: Text(day),
                        selected: selected,
                        onSelected: (_) => controller.toggleDay(day),
                        backgroundColor: Colors.white,
                        selectedColor: AppTheme.primary.withValues(alpha: 0.15),
                        checkmarkColor: AppTheme.primary,
                        labelStyle: TextStyle(
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.normal),
                        side: BorderSide(
                            color:
                                selected ? AppTheme.primary : AppTheme.divider),
                      );
                    }).toList(),
                  )),
              const SizedBox(height: 16),

              // Time slots
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Time Slots',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  TextButton.icon(
                    onPressed: () => controller.addTimeSlot(context),
                    icon: const Icon(Icons.add_rounded,
                        color: AppTheme.primary, size: 18),
                    label: const Text('Add Slot',
                        style: TextStyle(color: AppTheme.primary)),
                  ),
                ],
              ),
              Obx(() => Column(
                    children: List.generate(controller.slots.length, (i) {
                      final slot = controller.slots[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppTheme.success.withValues(alpha: 0.25)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.schedule_rounded,
                              size: 16, color: AppTheme.success),
                          const SizedBox(width: 8),
                          Text('${slot.startTime} – ${slot.endTime}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary)),
                          const Spacer(),
                          IconButton(
                              onPressed: () => controller.removeSlot(i),
                              icon: const Icon(Icons.close_rounded,
                                  size: 16, color: AppTheme.error),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints()),
                        ]),
                      );
                    }),
                  )),
              const SizedBox(height: 24),

              // Save button
              Obx(() => GradientButton(
                    label: isEdit ? 'Update Schedule' : 'Save Schedule',
                    onPressed: controller.isSaving.value
                        ? null
                        : controller.saveSchedule,
                    isLoading: controller.isSaving.value,
                    icon: isEdit ? Icons.update_rounded : Icons.save_rounded,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

// ✅ Extension to access private _clearForm from view
extension ScheduleControllerExt on ScheduleController {
  void _clearForm() {
    titleController.clear();
    slots.clear();
    selectedDays.clear();
    selectedWatchman.value = null;
    selectedLocation.value = null;
    selectedQRIds.clear();
    selectAllQR.value = false;
    locationQRCodes.clear();
    isEditing.value = false;
    editingSchedule = null;
  }
}
