// my_schedule_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/watchman_dashboard_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/common_widgets.dart';

class MyScheduleView extends StatelessWidget {
  const MyScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<WatchmanDashboardController>();

    return Scaffold(
      appBar: const GradientAppBar(title: 'My Schedule'),
      body: Obx(() {
        if (controller.todaySchedules.isEmpty) {
          return const EmptyState(
            icon: Icons.event_busy_rounded,
            title: 'No Schedule Today',
            subtitle: 'Contact your building owner to set up a patrol schedule',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: controller.todaySchedules.map((s) {
            return _ScheduleCard(schedule: s);
          }).toList(),
        );
      }),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final ScheduleModel schedule;
  const _ScheduleCard({required this.schedule});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(schedule.title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            ...schedule.slots.map((slot) {
              final active = slot.isCurrentlyActive();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: active
                      ? AppTheme.success.withValues(alpha: 0.08)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active
                        ? AppTheme.success.withValues(alpha: 0.3)
                        : AppTheme.divider,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      active
                          ? Icons.play_circle_rounded
                          : Icons.schedule_rounded,
                      color: active
                          ? AppTheme.success
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${slot.startTime} – ${slot.endTime}',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: active
                              ? AppTheme.success
                              : AppTheme.textPrimary),
                    ),
                    if (active) ...[
                      const Spacer(),
                      const StatusBadge(
                          label: 'NOW',
                          color: AppTheme.success,
                          icon: Icons.fiber_manual_record),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: schedule.weekdays
                  .map((d) => Chip(
                        label: Text(d,
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.primary)),
                        backgroundColor:
                            AppTheme.primary.withValues(alpha: 0.1),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
