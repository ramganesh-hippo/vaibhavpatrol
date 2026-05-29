import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../modules/owner/controllers/schedule_controller.dart';
import '../../data/models/app_models.dart';
import '../../widgets/common_widgets.dart';

class WebScheduleView extends StatefulWidget {
  const WebScheduleView({super.key});

  @override
  State<WebScheduleView> createState() => _WebScheduleViewState();
}

class _WebScheduleViewState extends State<WebScheduleView> {
  late final ScheduleController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = Get.find<ScheduleController>();
    ctrl.refreshWatchmen();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Patrol Schedules',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _prepareAndShow(context, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Schedule'),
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
          Expanded(
            child: Obx(() {
              if (ctrl.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (ctrl.schedules.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_outlined,
                          size: 56,
                          color: AppTheme.textSecondary.withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      const Text('No schedules yet',
                          style: TextStyle(
                              fontSize: 15, color: AppTheme.textSecondary)),
                      const SizedBox(height: 8),
                      const Text('Click "Add Schedule" to create one',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                );
              }
              return GridView.builder(
                gridDelegate:
                    const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 480,
                  mainAxisExtent: 280,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: ctrl.schedules.length,
                itemBuilder: (_, i) {
                  final s = ctrl.schedules[i];
                  return _ScheduleCard(
                    schedule: s,
                    ctrl: ctrl,
                    onEdit: () => _prepareAndShow(context, s),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _prepareAndShow(
      BuildContext context, ScheduleModel? schedule) async {
    if (schedule != null) {
      await ctrl.openEditSchedule(schedule, context);
    } else {
      // Clear form for new schedule
      ctrl.titleController.clear();
      ctrl.slots.clear();
      ctrl.selectedDays.clear();
      ctrl.selectedWatchman.value = null;
      ctrl.selectedLocation.value = null;
      ctrl.selectedQRIds.clear();
      ctrl.selectAllQR.value = false;
      ctrl.locationQRCodes.clear();
      ctrl.isEditing.value = false;
      ctrl.editingSchedule = null;
    }
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WebScheduleDialog(ctrl: ctrl),
    );
  }
}

// ─── Schedule Card ─────────────────────────────────────────────────────────────

class _ScheduleCard extends StatelessWidget {
  final ScheduleModel schedule;
  final ScheduleController ctrl;
  final VoidCallback onEdit;
  const _ScheduleCard(
      {required this.schedule, required this.ctrl, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppTheme.primary,
      AppTheme.accent,
      AppTheme.warning,
      AppTheme.success,
      const Color(0xFF7B1FA2),
    ];
    final color = colors[schedule.id.hashCode.abs() % colors.length];
    final watchmanLabel = ctrl.getWatchmanName(schedule.watchmanId);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.schedule_rounded, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(schedule.locationName ?? schedule.title,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: color),
                        overflow: TextOverflow.ellipsis),
                    Text(watchmanLabel,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textSecondary),
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    color: AppTheme.textSecondary, size: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') ctrl.deleteSchedule(schedule.id);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit_rounded,
                            size: 16, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Text('Edit',
                            style: TextStyle(color: AppTheme.primary)),
                      ])),
                  PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_outline_rounded,
                            size: 16, color: AppTheme.error),
                        SizedBox(width: 8),
                        Text('Delete',
                            style: TextStyle(color: AppTheme.error)),
                      ])),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 4,
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map((d) {
              final active = schedule.weekdays.contains(d);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: active
                      ? color.withValues(alpha: 0.12)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: active
                          ? color.withValues(alpha: 0.3)
                          : AppTheme.divider),
                ),
                child: Text(d,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: active ? color : AppTheme.textSecondary)),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: schedule.slots.map((slot) {
                final isActive = slot.isCurrentlyActive();
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppTheme.success.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isActive
                        ? Border.all(
                            color: AppTheme.success.withValues(alpha: 0.3))
                        : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isActive
                            ? Icons.play_circle_rounded
                            : Icons.access_time_rounded,
                        size: 13,
                        color: isActive
                            ? AppTheme.success
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text('${slot.startTime} – ${slot.endTime}',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? AppTheme.success
                                  : AppTheme.textPrimary)),
                      const Spacer(),
                      if (isActive)
                        const StatusBadge(
                            label: 'ACTIVE',
                            color: AppTheme.success,
                            icon: Icons.circle)
                      else if (slot.gracePeriodMinutes > 0)
                        Text('+${slot.gracePeriodMinutes}m grace',
                            style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textSecondary)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          Row(
            children: [
              const Icon(Icons.qr_code_scanner_rounded,
                  size: 13, color: AppTheme.textSecondary),
              const SizedBox(width: 6),
              Text(
                '${schedule.requiredScanCount} scan${schedule.requiredScanCount == 1 ? '' : 's'} required',
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Web Schedule Dialog ────────────────────────────────────────────────────────

class _WebScheduleDialog extends StatefulWidget {
  final ScheduleController ctrl;
  const _WebScheduleDialog({required this.ctrl});

  @override
  State<_WebScheduleDialog> createState() => _WebScheduleDialogState();
}

class _WebScheduleDialogState extends State<_WebScheduleDialog> {
  ScheduleController get ctrl => widget.ctrl;

  @override
  void initState() {
    super.initState();
    // Give the dialog's own context so saveSchedule() closes it via the
    // correct navigator entry (the dialog route pushed by showDialog).
    ctrl.setSheetContext(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 720,
        height: 640,
        child: Form(
          key: ctrl.formKey,
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(child: _buildBody(context)),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 12, 18),
      decoration: const BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Obx(() => Text(
                ctrl.isEditing.value ? 'Edit Schedule' : 'New Schedule',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700),
              )),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          AppTextField(
            controller: ctrl.titleController,
            label: 'Schedule Title',
            hint: 'e.g. Night Patrol',
            prefixIcon: Icons.label_outline_rounded,
            validator: (v) => v == null || v.isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 16),

          // Watchman + Location row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _WatchmanDropdown(ctrl: ctrl)),
              const SizedBox(width: 16),
              Expanded(child: _LocationDropdown(ctrl: ctrl)),
            ],
          ),
          const SizedBox(height: 16),

          // QR Gate selection
          _QRGateSelector(ctrl: ctrl),

          // Days of week
          const Text('Active Days',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          Obx(() => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ctrl.allDays.map((day) {
                  final selected = ctrl.selectedDays.contains(day);
                  return FilterChip(
                    label: Text(day),
                    selected: selected,
                    onSelected: (_) => ctrl.toggleDay(day),
                    backgroundColor: Colors.white,
                    selectedColor: AppTheme.primary.withValues(alpha: 0.15),
                    checkmarkColor: AppTheme.primary,
                    labelStyle: TextStyle(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.normal),
                    side: BorderSide(
                        color: selected ? AppTheme.primary : AppTheme.divider),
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
                onPressed: () => ctrl.addTimeSlot(context),
                icon: const Icon(Icons.add_rounded,
                    color: AppTheme.primary, size: 18),
                label: const Text('Add Slot',
                    style: TextStyle(color: AppTheme.primary)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Obx(() {
            if (ctrl.slots.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(8)),
                child: const Text('No time slots added yet',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              );
            }
            return Column(
              children: ctrl.slots.asMap().entries.map((e) {
                final i = e.key;
                final slot = e.value;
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
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          size: 16, color: AppTheme.success),
                      const SizedBox(width: 8),
                      Text('${slot.startTime} – ${slot.endTime}',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary)),
                      if (slot.gracePeriodMinutes > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: AppTheme.warning.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4)),
                          child: Text('+${slot.gracePeriodMinutes}m grace',
                              style: const TextStyle(
                                  fontSize: 10, color: AppTheme.warning)),
                        ),
                      ],
                      const Spacer(),
                      IconButton(
                        onPressed: () => ctrl.removeSlot(i),
                        icon: const Icon(Icons.close_rounded,
                            size: 16, color: AppTheme.error),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          Obx(() {
                final saving = ctrl.isSaving.value;
                final editing = ctrl.isEditing.value;
                return ElevatedButton(
                  onPressed: saving ? null : ctrl.saveSchedule,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(
                          editing ? 'Update Schedule' : 'Save Schedule',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                );
              }),
        ],
      ),
    );
  }
}

// ─── Watchman Dropdown ────────────────────────────────────────────────────────

class _WatchmanDropdown extends StatelessWidget {
  final ScheduleController ctrl;
  const _WatchmanDropdown({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Assign To',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            DropdownButtonFormField<UserModel?>(
              initialValue: ctrl.selectedWatchman.value,
              onChanged: (v) => ctrl.selectedWatchman.value = v,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.divider)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.divider)),
              ),
              hint: const Text('All Watchmen',
                  style: TextStyle(fontSize: 13)),
              items: [
                const DropdownMenuItem<UserModel?>(
                    value: null,
                    child: Row(children: [
                      Icon(Icons.people_rounded,
                          size: 18, color: AppTheme.accent),
                      SizedBox(width: 8),
                      Text('All Watchmen'),
                    ])),
                ...ctrl.watchmen.map((w) => DropdownMenuItem<UserModel?>(
                      value: w,
                      child: Row(children: [
                        AppAvatar(
                            imageUrl: w.profileImageUrl,
                            initials: w.initials,
                            radius: 14),
                        const SizedBox(width: 8),
                        Text(w.name, style: const TextStyle(fontSize: 13)),
                      ]),
                    )),
              ],
            ),
          ],
        ));
  }
}

// ─── Location Dropdown ────────────────────────────────────────────────────────

class _LocationDropdown extends StatelessWidget {
  final ScheduleController ctrl;
  const _LocationDropdown({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Location *',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            if (ctrl.locations.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.warning.withValues(alpha: 0.3)),
                ),
                child: const Row(children: [
                  Icon(Icons.warning_rounded,
                      color: AppTheme.warning, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No locations yet. Add locations in QR Codes first.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                ]),
              )
            else
              DropdownButtonFormField<LocationModel?>(
                initialValue: ctrl.selectedLocation.value,
                onChanged: ctrl.onLocationSelected,
                validator: (v) => v == null ? 'Select a location' : null,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppTheme.divider)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppTheme.divider)),
                ),
                hint: const Text('Select location',
                    style: TextStyle(fontSize: 13)),
                items: ctrl.locations
                    .map((l) => DropdownMenuItem<LocationModel?>(
                          value: l,
                          child: Row(children: [
                            const Icon(Icons.location_on_rounded,
                                size: 18, color: AppTheme.accent),
                            const SizedBox(width: 8),
                            Text(l.name,
                                style: const TextStyle(fontSize: 13)),
                          ]),
                        ))
                    .toList(),
              ),
          ],
        ));
  }
}

// ─── QR Gate Selector ─────────────────────────────────────────────────────────

class _QRGateSelector extends StatelessWidget {
  final ScheduleController ctrl;
  const _QRGateSelector({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.selectedLocation.value == null) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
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
              Obx(() => TextButton(
                    onPressed: ctrl.toggleSelectAllQR,
                    child: Text(
                      ctrl.selectAllQR.value ? 'Deselect All' : 'Select All',
                      style: const TextStyle(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  )),
            ]),
            Obx(() => Text(
                  '${ctrl.selectedQRIds.length} of ${ctrl.locationQRCodes.length} selected',
                  style: TextStyle(
                      fontSize: 12,
                      color: ctrl.selectedQRIds.isEmpty
                          ? AppTheme.error
                          : AppTheme.success,
                      fontWeight: FontWeight.w500),
                )),
            const SizedBox(height: 10),
            Obx(() {
              if (ctrl.locationQRCodes.isEmpty) {
                return Container(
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
                );
              }
              return Container(
                decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.divider),
                    borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: ctrl.locationQRCodes.asMap().entries.map((entry) {
                    final i = entry.key;
                    final qr = entry.value;
                    final isSelected = ctrl.selectedQRIds.contains(qr.id);
                    final isFirst = i == 0;
                    final isLast = i == ctrl.locationQRCodes.length - 1;
                    return Column(children: [
                      InkWell(
                        onTap: () => ctrl.toggleQRSelection(qr.id),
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
                                        fontSize: 11)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                            color: AppTheme.textSecondary)),
                                ],
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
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
                        const Divider(height: 1, color: AppTheme.divider),
                    ]);
                  }).toList(),
                ),
              );
            }),
          ],
        ),
      );
    });
  }
}
