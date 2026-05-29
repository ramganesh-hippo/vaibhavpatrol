import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme/app_theme.dart';
import '../data/services/auth_service.dart';
import '../routes/app_routes.dart';
import 'views/web_watchmen_view.dart';
import 'views/web_schedule_view.dart';
import 'views/web_qr_view.dart';
import 'views/web_scan_logs_view.dart';

class WebShell extends StatefulWidget {
  const WebShell({super.key});

  @override
  State<WebShell> createState() => _WebShellState();
}

class _WebShellState extends State<WebShell> {
  int _selectedIndex = 0;
  bool _userCollapsed = false;
  final AuthService _authService = Get.find();

  static const _autoCollapseWidth = 860.0;
  static const _expandedWidth = 230.0;
  static const _collapsedWidth = 64.0;

  static const _navItems = [
    _NavItem(icon: Icons.people_rounded, label: 'Watchmen', index: 0),
    _NavItem(icon: Icons.schedule_rounded, label: 'Schedules', index: 1),
    _NavItem(icon: Icons.qr_code_rounded, label: 'QR Codes', index: 2),
    _NavItem(icon: Icons.assessment_rounded, label: 'Reports', index: 3),
  ];

  bool _isCollapsed(double screenWidth) =>
      _userCollapsed || screenWidth < _autoCollapseWidth;

  Widget _page() {
    switch (_selectedIndex) {
      case 0:
        return const WebWatchmenView();
      case 1:
        return const WebScheduleView();
      case 2:
        return const WebQRView();
      case 3:
        return const WebScanLogsView();
      default:
        return const WebWatchmenView();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final collapsed = _isCollapsed(screenWidth);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: collapsed ? _collapsedWidth : _expandedWidth,
            child: _buildSidebar(collapsed),
          ),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(collapsed),
                Expanded(child: _page()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Sidebar ────────────────────────────────────────────────────────────────
  Widget _buildSidebar(bool collapsed) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
      child: Column(
        children: [
          _buildLogo(collapsed),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                  horizontal: collapsed ? 8 : 10),
              children: _navItems
                  .map((item) => _buildNavItem(item, collapsed))
                  .toList(),
            ),
          ),
          _buildCollapseToggle(collapsed),
          _buildUserFooter(collapsed),
        ],
      ),
    );
  }

  Widget _buildLogo(bool collapsed) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          collapsed ? 12 : 16, 28, collapsed ? 12 : 16, 18),
      child: collapsed
          ? Center(
              child: Image.asset('assets/images/vj_icon.png',
                  height: 36, width: 36),
            )
          : Row(
              children: [
                Image.asset('assets/images/vj_icon.png',
                    height: 40, width: 40),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Vaibhav',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3)),
                    Text('Patrol',
                        style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                            letterSpacing: 1.5)),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildNavItem(_NavItem item, bool collapsed) {
    final selected = _selectedIndex == item.index;
    return Tooltip(
      message: collapsed ? item.label : '',
      preferBelow: false,
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = item.index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 4),
          padding: EdgeInsets.symmetric(
              horizontal: collapsed ? 0 : 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: Colors.white.withValues(alpha: 0.25))
                : null,
          ),
          child: collapsed
              ? Center(
                  child: Icon(item.icon,
                      color: selected ? Colors.white : Colors.white60,
                      size: 22),
                )
              : Row(
                  children: [
                    Icon(item.icon,
                        color: selected ? Colors.white : Colors.white60,
                        size: 19),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (selected)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildCollapseToggle(bool collapsed) {
    return GestureDetector(
      onTap: () => setState(() => _userCollapsed = !_userCollapsed),
      child: Container(
        margin: EdgeInsets.symmetric(
            horizontal: collapsed ? 8 : 10, vertical: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Icon(
            collapsed
                ? Icons.chevron_right_rounded
                : Icons.chevron_left_rounded,
            color: Colors.white60,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildUserFooter(bool collapsed) {
    return Container(
      padding: collapsed
          ? const EdgeInsets.symmetric(vertical: 12)
          : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.2))),
      ),
      child: Obx(() {
        final user = _authService.currentUser.value;
        if (collapsed) {
          return Tooltip(
            message: user?.name ?? 'Owner',
            child: Center(
              child: GestureDetector(
                onTap: () async {
                  await _authService.signOut();
                  Get.offAllNamed(AppRoutes.login);
                },
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    user?.initials ?? 'O',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          );
        }
        return Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Text(
                user?.initials ?? 'O',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? 'Owner',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    user?.email ?? '',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 10),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () async {
                await _authService.signOut();
                Get.offAllNamed(AppRoutes.login);
              },
              icon: const Icon(Icons.logout_rounded,
                  color: Colors.white60, size: 17),
              tooltip: 'Sign Out',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        );
      }),
    );
  }

  // ── Top Bar ────────────────────────────────────────────────────────────────
  Widget _buildTopBar(bool collapsed) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Text(
            _navItems[_selectedIndex].label,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary),
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    size: 13, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text(
                  _formatDate(),
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final int index;
  const _NavItem(
      {required this.icon, required this.label, required this.index});
}
