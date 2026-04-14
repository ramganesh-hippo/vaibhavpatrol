import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/watchman_dashboard_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/common_widgets.dart';

class WatchmanDashboardView extends GetView<WatchmanDashboardController> {
  const WatchmanDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              color: AppTheme.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTodayStats(),
                    const SizedBox(height: 20),
                    // ✅ Schedules list — tap to open scan
                    _buildSchedulesList(context),
                    const SizedBox(height: 20),
                    _buildNavActions(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Row(
            children: [
              Obx(() => AppAvatar(
                    imageUrl: controller.currentUser?.profileImageUrl,
                    initials: controller.currentUser?.initials ?? 'W',
                    radius: 24,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  )),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Guard Dashboard',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13)),
                    Obx(() => Text(controller.currentUser?.name ?? 'Watchman',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700))),
                  ],
                ),
              ),
              IconButton(
                  onPressed: () => Get.toNamed(AppRoutes.mySchedule),
                  icon: const Icon(Icons.calendar_month_rounded,
                      color: Colors.white)),
              IconButton(
                  onPressed: controller.signOut,
                  icon: const Icon(Icons.logout_rounded,
                      color: Colors.white, size: 22)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayStats() {
    return Obx(() => Row(
          children: [
            Expanded(
                child: _miniStatCard(
                    'Scans Today',
                    '${controller.totalScansToday}',
                    Icons.qr_code_rounded,
                    AppTheme.primary)),
            const SizedBox(width: 14),
            Expanded(
                child: _miniStatCard('On-Time', '${controller.onTimeScans}',
                    Icons.check_circle_rounded, AppTheme.success)),
            const SizedBox(width: 14),
            Expanded(
                child: _miniStatCard(
                    'Rounds',
                    '${controller.completedRoundsToday}',
                    Icons.loop_rounded,
                    AppTheme.accent)),
          ],
        ));
  }

  Widget _miniStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        Text(label,
            style: const TextStyle(
                fontSize: 10,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500),
            textAlign: TextAlign.center),
      ]),
    );
  }

  // ✅ Schedules list — tap to open scan screen for that schedule
  Widget _buildSchedulesList(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: "Today's Patrol Schedules"),
        const SizedBox(height: 12),
        Obx(() {
          if (controller.todaySchedules.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.divider)),
              child: const Center(
                  child: Column(children: [
                Icon(Icons.event_busy_rounded,
                    color: AppTheme.textSecondary, size: 32),
                SizedBox(height: 8),
                Text('No schedule for today',
                    style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600)),
              ])),
            );
          }

          // Sort schedules: active slots first, then completed, then upcoming, then all-missed
          final sortedSchedules = [...controller.todaySchedules]..sort((a, b) {
              int schedulePriority(ScheduleModel s) {
                if (s.slots.any((slot) => slot.isCurrentlyActive())) return 0;
                if (s.slots.any((slot) => controller.isSlotCompleted(slot))) return 1;
                if (s.slots.any((slot) => !slot.isPast() && !slot.isCurrentlyActive())) return 2;
                return 3;
              }
              return schedulePriority(a).compareTo(schedulePriority(b));
            });

          return Column(
            children: sortedSchedules.map((schedule) {
              return _ScheduleCard(
                schedule: schedule,
                controller: controller,
                onTap: () => _openScanForSchedule(context, schedule),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  void _openScanForSchedule(BuildContext context, ScheduleModel schedule) {
    // Pass schedule as route argument — the fresh ScanController reads it in onInit
    Get.toNamed(AppRoutes.scan, arguments: schedule);
  }

  Widget _buildNavActions() {
    return Row(
      children: [
        Expanded(
            child: _navButton(
                icon: Icons.history_rounded,
                label: 'Scan History',
                color: AppTheme.accent,
                onTap: () => Get.toNamed(AppRoutes.scanHistory))),
        const SizedBox(width: 14),
        Expanded(
            child: _navButton(
                icon: Icons.calendar_today_rounded,
                label: 'My Schedule',
                color: AppTheme.warning,
                onTap: () => Get.toNamed(AppRoutes.mySchedule))),
      ],
    );
  }

  Widget _navButton(
      {required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.25))),
        child: Column(children: [
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24)),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
        ]),
      ),
    );
  }
}

// ✅ Schedule card — shows status, gates, tap to scan
class _ScheduleCard extends StatelessWidget {
  final ScheduleModel schedule;
  final WatchmanDashboardController controller;
  final VoidCallback onTap;

  const _ScheduleCard(
      {required this.schedule, required this.controller, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // ✅ Sort: Active (Scan Now) first → Completed → Missed → Upcoming last
      final allSlots = [...schedule.slots]..sort((a, b) {
          int priority(ScheduleSlot s) {
            if (s.isCurrentlyActive()) return 0;
            if (controller.isSlotCompleted(s)) return 1;
            if (!s.isPast() && !s.isCurrentlyActive()) return 2; // Upcoming
            return 3; // Missed
          }
          return priority(a).compareTo(priority(b));
        });

      return Column(
        children: allSlots.map((slot) {
          final isActive = slot.isCurrentlyActive();
          final isCompleted = controller.isSlotCompleted(slot);
          final isPast = slot.isPast();

          Color borderColor;
          Color bgColor;
          Color iconColor;
          String statusLabel;
          Widget? actionButton;

          if (isCompleted) {
            borderColor = AppTheme.success.withValues(alpha: 0.4);
            bgColor = AppTheme.success.withValues(alpha: 0.05);
            iconColor = AppTheme.success;
            statusLabel = 'Completed ✓';
          } else if (isActive) {
            borderColor = AppTheme.primary.withValues(alpha: 0.5);
            bgColor = AppTheme.primary.withValues(alpha: 0.05);
            iconColor = AppTheme.primary;
            statusLabel = 'Active Now';
            // ✅ Tap to scan button
            actionButton = GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(20)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text('Scan Now',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ]),
              ),
            );
          } else if (isPast) {
            borderColor = AppTheme.error.withValues(alpha: 0.3);
            bgColor = AppTheme.error.withValues(alpha: 0.03);
            iconColor = AppTheme.error;
            statusLabel = 'Missed';
          } else {
            borderColor = AppTheme.divider;
            bgColor = Colors.white;
            iconColor = AppTheme.textSecondary;
            statusLabel = 'Upcoming';
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Location + schedule name
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(schedule.title,
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: iconColor)),
                            if (schedule.locationName != null)
                              Row(children: [
                                Icon(Icons.location_on_rounded,
                                    size: 12,
                                    color: iconColor.withValues(alpha: 0.7)),
                                const SizedBox(width: 2),
                                Text(schedule.locationName!,
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: iconColor.withValues(alpha: 0.8))),
                              ]),
                            Text('${slot.startTime} – ${slot.endTime}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: iconColor,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      if (actionButton != null)
                        actionButton
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                              color: iconColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(statusLabel,
                              style: TextStyle(
                                  color: iconColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),

                  // ✅ Gate progress with missing indicators
                  if (schedule.requiredScanCount > 0) ...[
                    const SizedBox(height: 12),
                    _buildGateProgress(schedule, slot, isCompleted),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  Widget _buildGateProgress(
      ScheduleModel schedule, ScheduleSlot slot, bool isCompleted) {
    final scannedInSlot = controller.getScansForSlot(slot, schedule.id);
    final total = schedule.requiredScanCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('${scannedInSlot.length}/$total gates',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
            const Spacer(),
            if (scannedInSlot.isNotEmpty)
              Text(_formatDuration(scannedInSlot),
                  style: const TextStyle(
                      fontSize: 10, color: AppTheme.textSecondary)),
          ],
        ),
        const SizedBox(height: 6),
        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total > 0 ? scannedInSlot.length / total : 0,
            minHeight: 6,
            backgroundColor: AppTheme.divider,
            valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted ? AppTheme.success : AppTheme.primary),
          ),
        ),
        const SizedBox(height: 8),
        // ✅ Per-gate status dots with missing indicators
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(total, (i) {
              ScanLogModel? scan;
              if (i < scannedInSlot.length) scan = scannedInSlot[i];

              final isMissed = scan == null && slot.isPast();
              final isScanned = scan != null;
              final isOnTime =
                  isScanned && scan.status.trim().toLowerCase() == 'ontime';

              Color dotColor = isMissed
                  ? AppTheme.error.withValues(alpha: 0.5)
                  : isScanned
                      ? (isOnTime ? AppTheme.success : AppTheme.warning)
                      : AppTheme.divider;

              return Row(children: [
                Column(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isMissed
                          ? AppTheme.error.withValues(alpha: 0.1)
                          : dotColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: dotColor, width: 1.5),
                    ),
                    child: Center(
                        child: isMissed
                            ? const Icon(Icons.close_rounded,
                                size: 14, color: AppTheme.error)
                            : isScanned
                                ? const Icon(Icons.check_rounded,
                                    size: 14, color: AppTheme.success)
                                : Text('${i + 1}',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: dotColor))),
                  ),
                  const SizedBox(height: 2),
                  Text(
                      isMissed
                          ? 'Miss'
                          : isScanned
                              ? 'Done'
                              : '${i + 1}',
                      style: TextStyle(
                          fontSize: 8,
                          color: dotColor,
                          fontWeight: FontWeight.w600)),
                ]),
                if (i < total - 1)
                  Container(
                      width: 12,
                      height: 1,
                      margin: const EdgeInsets.only(bottom: 14),
                      color: AppTheme.divider),
              ]);
            }),
          ),
        ),
      ],
    );
  }

  String _formatDuration(List<ScanLogModel> scans) {
    if (scans.length < 2) return '';
    final sorted = List<ScanLogModel>.from(scans)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
    final diff = sorted.last.scannedAt.difference(sorted.first.scannedAt);
    if (diff.inMinutes < 1) return '${diff.inSeconds}s total';
    return '${diff.inMinutes}m ${diff.inSeconds % 60}s total';
  }
}
