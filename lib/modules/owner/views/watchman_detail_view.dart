import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/common_widgets.dart';

class WatchmanDetailView extends StatelessWidget {
  const WatchmanDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final UserModel watchman = Get.arguments as UserModel;

    return Scaffold(
      appBar: const GradientAppBar(title: 'Watchman Details'),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile header
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                children: [
                  AppAvatar(
                    imageUrl: watchman.profileImageUrl,
                    initials: watchman.initials,
                    radius: 48,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  ),
                  const SizedBox(height: 14),
                  Text(watchman.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  StatusBadge(
                    label: watchman.isActive ? 'Active' : 'Inactive',
                    color: watchman.isActive ? AppTheme.success : AppTheme.error,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _InfoCard(items: [
                    _InfoItem(Icons.email_outlined, 'Email', watchman.email),
                    _InfoItem(Icons.phone_outlined, 'Phone', watchman.phone),
                    const _InfoItem(Icons.badge_outlined, 'Role', 'Watchman'),
                    _InfoItem(
                        Icons.calendar_today_rounded,
                        'Joined',
                        '${watchman.createdAt.day}/${watchman.createdAt.month}/${watchman.createdAt.year}'),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<_InfoItem> items;
  const _InfoCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: items
            .asMap()
            .entries
            .map((e) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(e.value.icon,
                                color: AppTheme.primary, size: 18),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.value.label,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary)),
                              Text(e.value.value,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (e.key < items.length - 1)
                      const Divider(height: 1, color: AppTheme.divider),
                  ],
                ))
            .toList(),
      ),
    );
  }
}

class _InfoItem {
  final IconData icon;
  final String label;
  final String value;
  const _InfoItem(this.icon, this.label, this.value);
}
