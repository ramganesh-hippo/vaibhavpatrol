import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../controllers/owner_dashboard_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/common_widgets.dart';

class OwnerDashboardView extends GetView<OwnerDashboardController> {
  const OwnerDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshStats,
              color: AppTheme.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildQuickActionsGrid(),
                    const SizedBox(height: 24),
                    _buildRecentAlerts(),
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

  // ── Header ────────────────────────────────────────────────────────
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
                    initials: controller.currentUser?.initials ?? 'O',
                    radius: 24,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  )),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good ${_greeting()}',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                    ),
                    Obx(() => Text(
                          controller.currentUser?.name ?? 'Owner',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700),
                        )),
                  ],
                ),
              ),
              // Alerts bell
              Obx(() => Stack(
                    children: [
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.notifications_rounded,
                            color: Colors.white, size: 26),
                      ),
                      if (controller.unreadAlerts.value > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                                color: AppTheme.error, shape: BoxShape.circle),
                            child: Text(
                              '${controller.unreadAlerts.value}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10),
                            ),
                          ),
                        ),
                    ],
                  )),
              IconButton(
                onPressed: controller.signOut,
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.white, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Quick Actions Grid ────────────────────────────────────────────
  Widget _buildQuickActionsGrid() {
    final actions = [
      _ActionItem(
        icon: Icons.people_rounded,
        label: 'Manage\nWatchmen',
        subtitle: 'Add & manage your team',
        color: AppTheme.primary,
        onTap: () => Get.toNamed(AppRoutes.manageWatchmen),
      ),
      _ActionItem(
        icon: Icons.qr_code_rounded,
        label: 'QR Code\nManager',
        subtitle: 'Generate gate QR codes',
        color: AppTheme.accent,
        onTap: () => Get.toNamed(AppRoutes.manageQR),
      ),
      _ActionItem(
        icon: Icons.schedule_rounded,
        label: 'Patrol\nSchedules',
        subtitle: 'Set patrol time slots',
        color: AppTheme.warning,
        onTap: () => Get.toNamed(AppRoutes.schedules),
      ),
      _ActionItem(
        icon: Icons.assessment_rounded,
        label: 'Scan\nReports',
        subtitle: 'View scan logs & stats',
        color: AppTheme.success,
        onTap: () => Get.toNamed(AppRoutes.scanLogs),
      ),
      // _ActionItem(
      //   icon: Icons.admin_panel_settings_rounded,
      //   label: 'Manage\nOwners',
      //   subtitle: 'Add & manage co-owners',
      //   color: const Color(0xFF6A1B9A), // Purple
      //   onTap: () => Get.toNamed(AppRoutes.manageOwners),
      // ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.8,
          children: actions
              .asMap()
              .entries
              .map((e) => _actionGridCard(e.value, e.key))
              .toList(),
        ),
      ],
    );
  }

  Widget _actionGridCard(_ActionItem item, int index) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: item.color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
                color: item.color.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, color: item.color, size: 26),
            ),

            // Labels
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: item.color,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      )
          .animate()
          .scale(
              duration: 300.ms,
              curve: Curves.easeOut,
              delay: Duration(milliseconds: index * 80))
          .fadeIn(delay: Duration(milliseconds: index * 80)),
    );
  }

  // ── Recent Alerts ─────────────────────────────────────────────────
  Widget _buildRecentAlerts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recent Alerts',
          action: 'View All',
          onAction: () => Get.toNamed(AppRoutes.scanLogs),
        ),
        const SizedBox(height: 14),
        Obx(() {
          if (controller.alerts.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.divider),
              ),
              child: const Center(
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline_rounded,
                        color: AppTheme.success, size: 36),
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
            );
          }
          return Column(
            children:
                controller.alerts.take(5).map((a) => _alertTile(a)).toList(),
          );
        }),
      ],
    );
  }

  Widget _alertTile(alert) {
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

    return GestureDetector(
      onTap: () => controller.markAlertRead(alert.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alert.isRead ? Colors.white : color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: alert.isRead ? AppTheme.divider : color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                alert.message,
                style: TextStyle(
                    fontSize: 13,
                    color: alert.isRead
                        ? AppTheme.textSecondary
                        : AppTheme.textPrimary,
                    fontWeight:
                        alert.isRead ? FontWeight.normal : FontWeight.w600),
              ),
            ),
            if (!alert.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning,';
    if (hour < 17) return 'Afternoon,';
    return 'Evening,';
  }
}

// ── Action Item Model ─────────────────────────────────────────────────
class _ActionItem {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
}
