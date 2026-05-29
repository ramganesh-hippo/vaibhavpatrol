import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_theme.dart';
import '../../modules/owner/controllers/owner_dashboard_controller.dart';

class WebDashboardView extends StatelessWidget {
  const WebDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<OwnerDashboardController>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats row
          Obx(() => _buildStatsRow(ctrl)),
          const SizedBox(height: 28),
          // Alerts
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: Obx(() => _buildAlertsTable(ctrl))),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: _buildQuickActions(ctrl)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(OwnerDashboardController ctrl) {
    final stats = ctrl.stats;
    final items = [
      _StatCard(
        label: 'Total Watchmen',
        value: '${stats['totalWatchmen'] ?? 0}',
        icon: Icons.people_rounded,
        color: AppTheme.primary,
        sub: 'Registered',
      ),
      _StatCard(
        label: 'Active Watchmen',
        value: '${stats['activeWatchmen'] ?? 0}',
        icon: Icons.verified_user_rounded,
        color: AppTheme.success,
        sub: 'Currently active',
      ),
      _StatCard(
        label: 'Rounds Today',
        value: '${stats['completedRoundsToday'] ?? 0}',
        icon: Icons.repeat_rounded,
        color: AppTheme.accent,
        sub: 'Completed',
      ),
      _StatCard(
        label: 'On-Time Rate',
        value: '${stats['onTimeRate'] ?? 0}%',
        icon: Icons.timer_rounded,
        color: AppTheme.warning,
        sub: 'Compliance',
      ),
    ];

    return Row(
      children: items
          .map((s) => Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: s.color.withValues(alpha: 0.15)),
                    boxShadow: [
                      BoxShadow(
                          color: s.color.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: s.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(s.icon, color: s.color, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.value,
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: s.color)),
                          Text(s.label,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500)),
                          Text(s.sub,
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _buildAlertsTable(OwnerDashboardController ctrl) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              children: [
                const Text('Recent Alerts',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
                const Spacer(),
                if (ctrl.unreadAlerts.value > 0)
                  TextButton(
                    onPressed: ctrl.markAllRead,
                    child: Text('Mark all read (${ctrl.unreadAlerts.value})',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.primary)),
                  ),
              ],
            ),
          ),
          const Divider(height: 16, color: AppTheme.divider),
          if (ctrl.alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline_rounded,
                        color: AppTheme.success, size: 40),
                    SizedBox(height: 8),
                    Text('No alerts today!',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                    Text('All rounds completed on time',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            )
          else
            ...ctrl.alerts.take(8).map((a) => _alertRow(a, ctrl)),
        ],
      ),
    );
  }

  Widget _alertRow(alert, OwnerDashboardController ctrl) {
    Color color;
    IconData icon;
    switch (alert.type) {
      case 'missed_scan':
        color = AppTheme.error;
        icon = Icons.cancel_rounded;
        break;
      case 'late_scan':
        color = AppTheme.warning;
        icon = Icons.schedule_rounded;
        break;
      default:
        color = AppTheme.primary;
        icon = Icons.info_rounded;
    }

    return InkWell(
      onTap: () => ctrl.markAlertRead(alert.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: alert.isRead ? Colors.transparent : color.withValues(alpha: 0.04),
          border: const Border(bottom: BorderSide(color: AppTheme.divider, width: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(alert.message,
                  style: TextStyle(
                      fontSize: 13,
                      color: alert.isRead
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary,
                      fontWeight: alert.isRead
                          ? FontWeight.normal
                          : FontWeight.w600)),
            ),
            if (!alert.isRead)
              Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                      color: color, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(OwnerDashboardController ctrl) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Text('Quick Actions',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
          ),
          const Divider(height: 16, color: AppTheme.divider),
          _quickBtn(Icons.refresh_rounded, 'Refresh Stats', AppTheme.primary,
              ctrl.refreshStats),
          _quickBtn(Icons.mark_email_read_rounded, 'Mark All Alerts Read',
              AppTheme.success, ctrl.markAllRead),
        ],
      ),
    );
  }

  Widget _quickBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _StatCard {
  final String label, value, sub;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color,
      required this.sub});
}
