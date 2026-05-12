import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/scan_history_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/common_widgets.dart';

class ScanHistoryView extends GetView<ScanHistoryController> {
  const ScanHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'My Scan History',
        actions: [
          // ✅ Date filter icon
          Obx(() => IconButton(
                onPressed: () => _showDateFilter(context),
                icon: Icon(
                  Icons.date_range_rounded,
                  color: controller.isDateFiltered.value
                      ? AppTheme.warning
                      : Colors.white,
                ),
                tooltip: 'Filter by date',
              )),
        ],
      ),
      body: Column(
        children: [
          // ✅ Date filter banner
          _buildDateBanner(),
          _buildSummaryBar(),
          _buildStatusTabs(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 4,
                  itemBuilder: (_, i) => const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: ShimmerLoader(height: 180),
                  ),
                );
              }
              if (controller.roundGroups.isEmpty) {
                return EmptyState(
                  icon: Icons.history_rounded,
                  title: controller.isDateFiltered.value
                      ? 'No Records Found'
                      : 'No Scan History',
                  subtitle: controller.isDateFiltered.value
                      ? 'No patrol records for the selected dates'
                      : 'Your completed patrol rounds will appear here',
                  actionLabel:
                      controller.isDateFiltered.value ? 'Clear Filter' : null,
                  onAction: controller.isDateFiltered.value
                      ? controller.clearDateFilter
                      : null,
                );
              }
              final showMissedOnly =
                  controller.selectedStatus.value == 'missed';
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.roundGroups.length,
                itemBuilder: (_, i) {
                  final round = controller.roundGroups[i];
                  return _RoundCard(
                          round: round, showMissedOnly: showMissedOnly)
                      .animate()
                      .slideY(begin: 0.1)
                      .fadeIn(delay: Duration(milliseconds: i * 60));
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  // ✅ Active filter banner
  Widget _buildDateBanner() {
    return Obx(() {
      if (!controller.isDateFiltered.value) {
        return const SizedBox.shrink();
      }
      final from = controller.fromDate.value;
      final to = controller.toDate.value;
      final fmt = DateFormat('dd MMM yyyy');
      return Container(
        decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.08)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.filter_alt_rounded,
                color: AppTheme.primary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Showing: ${from != null ? fmt.format(from) : ''}'
                ' — ${to != null ? fmt.format(to) : ''}',
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12),
              ),
            ),
            GestureDetector(
              onTap: controller.clearDateFilter,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(children: [
                  Icon(Icons.close_rounded, color: AppTheme.primary, size: 14),
                  SizedBox(width: 4),
                  Text('Clear',
                      style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSummaryBar() {
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Obx(() {
        final status = controller.selectedStatus.value;
        final rateColor = _getRateColor(controller.complianceRate);
        return Column(
          children: [
            Row(
              children: [
                _stat('Rounds', '${controller.totalRounds}', AppTheme.primary,
                    Icons.loop_rounded,
                    onTap: () => controller.setStatusFilter('all'),
                    isSelected: status == 'all'),
                _divider(),
                _stat('Complete', '${controller.completedRounds}',
                    AppTheme.success, Icons.check_circle_rounded,
                    onTap: () => controller.setStatusFilter('completed'),
                    isSelected: status == 'completed'),
                _divider(),
                _stat('On-Time', '${controller.onTimeScans}', AppTheme.accent,
                    Icons.schedule_rounded,
                    onTap: () => controller.setStatusFilter('ontime'),
                    isSelected: status == 'ontime'),
                _divider(),
                _stat('Late', '${controller.lateScans}', AppTheme.warning,
                    Icons.timer_off_rounded,
                    onTap: () => controller.setStatusFilter('late'),
                    isSelected: status == 'late'),
              ],
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => controller.setStatusFilter('ontime'),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(children: [
                    Text('Compliance Rate',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500)),
                    SizedBox(width: 6),
                    Icon(Icons.touch_app_rounded,
                        size: 12, color: AppTheme.textSecondary),
                  ]),
                  Text(
                    '${controller.complianceRate.toStringAsFixed(0)}%',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: rateColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: controller.complianceRate / 100,
                minHeight: 6,
                backgroundColor: AppTheme.divider,
                valueColor: AlwaysStoppedAnimation<Color>(rateColor),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildStatusTabs() {
    const tabs = [
      ('all', 'All', Icons.list_rounded, AppTheme.primary),
      ('completed', 'Completed', Icons.check_circle_rounded, AppTheme.success),
      ('late', 'Late', Icons.timer_off_rounded, AppTheme.warning),
      ('missed', 'Missed', Icons.cancel_rounded, AppTheme.error),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppTheme.divider))),
      child: Obx(() => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: tabs.map((t) {
                final (value, label, icon, color) = t;
                final selected = controller.selectedStatus.value == value;
                return GestureDetector(
                  onTap: () => controller.setStatusFilter(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? color : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: selected ? color : AppTheme.divider),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon,
                          size: 14,
                          color: selected ? Colors.white : color),
                      const SizedBox(width: 6),
                      Text(label,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected ? Colors.white : color)),
                    ]),
                  ),
                );
              }).toList(),
            ),
          )),
    );
  }

  Color _getRateColor(double rate) {
    if (rate >= 80) return AppTheme.success;
    if (rate >= 50) return AppTheme.warning;
    return AppTheme.error;
  }

  Widget _stat(String label, String value, Color color, IconData icon,
          {VoidCallback? onTap, bool isSelected = false}) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 4),
                Text(value,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 9, color: AppTheme.textSecondary),
                    textAlign: TextAlign.center),
                if (isSelected)
                  Container(
                    height: 2,
                    width: 18,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(1)),
                  ),
              ],
            ),
          ),
        ),
      );

  Widget _divider() => Container(height: 36, width: 1, color: AppTheme.divider);

  // ✅ Date range picker
  Future<void> _showDateFilter(BuildContext context) async {
    // Quick select chips + custom range
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _DateFilterSheet(controller: controller),
    );
  }
}

// ── Date Filter Bottom Sheet ────────────────────────────────────────
class _DateFilterSheet extends StatelessWidget {
  final ScanHistoryController controller;
  const _DateFilterSheet({required this.controller});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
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

          const Text('Filter by Date',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 16),

          // Quick select options
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _quickChip(context, 'Today', () {
                final start = DateTime(now.year, now.month, now.day);
                controller.setDateFilter(start, now);
                Navigator.pop(context);
              }),
              _quickChip(context, 'Yesterday', () {
                final yesterday = now.subtract(const Duration(days: 1));
                final start =
                    DateTime(yesterday.year, yesterday.month, yesterday.day);
                final end = DateTime(
                    yesterday.year, yesterday.month, yesterday.day, 23, 59, 59);
                controller.setDateFilter(start, end);
                Navigator.pop(context);
              }),
              _quickChip(context, 'Last 7 Days', () {
                final start = now.subtract(const Duration(days: 7));
                controller.setDateFilter(start, now);
                Navigator.pop(context);
              }),
              _quickChip(context, 'Last 30 Days', () {
                final start = now.subtract(const Duration(days: 30));
                controller.setDateFilter(start, now);
                Navigator.pop(context);
              }),
              _quickChip(context, 'This Month', () {
                final start = DateTime(now.year, now.month, 1);
                controller.setDateFilter(start, now);
                Navigator.pop(context);
              }),
              _quickChip(context, 'Last Month', () {
                final lastMonth = DateTime(now.year, now.month - 1, 1);
                final endOfLastMonth =
                    DateTime(now.year, now.month, 0, 23, 59, 59);
                controller.setDateFilter(lastMonth, endOfLastMonth);
                Navigator.pop(context);
              }),
            ],
          ),
          const SizedBox(height: 16),

          const Divider(color: AppTheme.divider),
          const SizedBox(height: 12),

          // Custom date range
          GestureDetector(
            onTap: () async {
              Navigator.pop(context);
              await _pickCustomRange(context);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.primary),
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.primary.withValues(alpha: 0.05),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_month_rounded,
                      color: AppTheme.primary, size: 18),
                  SizedBox(width: 8),
                  Text('Custom Date Range',
                      style: TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ],
              ),
            ),
          ),

          // Clear filter
          Obx(() {
            if (!controller.isDateFiltered.value) {
              return const SizedBox.shrink();
            }
            return Column(children: [
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () {
                  controller.clearDateFilter();
                  Navigator.pop(context);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.clear_rounded,
                          color: AppTheme.error, size: 18),
                      SizedBox(width: 8),
                      Text('Clear Filter',
                          style: TextStyle(
                              color: AppTheme.error,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ]);
          }),
        ],
      ),
    );
  }

  Widget _quickChip(BuildContext context, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
        ),
        child: Text(label,
            style: const TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ),
    );
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange:
          controller.fromDate.value != null && controller.toDate.value != null
              ? DateTimeRange(
                  start: controller.fromDate.value!,
                  end: controller.toDate.value!,
                )
              : null,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      controller.setDateFilter(picked.start, picked.end);
    }
  }
}

// ── Round Card ─────────────────────────────────────────────────────────
class _RoundCard extends StatelessWidget {
  final ScanRoundGroup round;
  final bool showMissedOnly;
  const _RoundCard({required this.round, this.showMissedOnly = false});

  // Keyed by roundId so expand state survives list rebuilds
  static final _expanded = <String, RxBool>{};

  RxBool get _isExpanded =>
      _expanded.putIfAbsent(round.roundId, () => true.obs);

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (round.overallStatus) {
      case 'ontime':
        statusColor = AppTheme.success;
        statusIcon = Icons.check_circle_rounded;
        statusLabel = 'On Time';
        break;
      case 'late':
        statusColor = AppTheme.warning;
        statusIcon = Icons.schedule_rounded;
        statusLabel = 'Late';
        break;
      case 'mixed':
        statusColor = AppTheme.accent;
        statusIcon = Icons.info_rounded;
        statusLabel = 'Mixed';
        break;
      case 'incomplete':
      default:
        statusColor = AppTheme.error;
        statusIcon = Icons.cancel_rounded;
        statusLabel = 'Incomplete';
    }

    return Obx(() => Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                  color: statusColor.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3))
            ],
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _isExpanded.value = !_isExpanded.value,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(16),
                      bottom: _isExpanded.value
                          ? Radius.zero
                          : const Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.15),
                                shape: BoxShape.circle),
                            child:
                                Icon(statusIcon, color: statusColor, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat('dd MMM yyyy')
                                      .format(round.startedAt),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppTheme.textPrimary),
                                ),
                                Text(
                                  DateFormat('hh:mm a').format(round.startedAt),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              StatusBadge(
                                  label: statusLabel,
                                  color: statusColor,
                                  icon: statusIcon),
                              const SizedBox(width: 8),
                              Icon(
                                _isExpanded.value
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: AppTheme.textSecondary,
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          // Scanned dots
                          Row(
                            children: List.generate(round.scans.length, (i) {
                              final isOnTime = round.scans[i].status
                                      .trim()
                                      .toLowerCase() ==
                                  'ontime';
                              return Container(
                                margin: const EdgeInsets.only(right: 4),
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: isOnTime
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                  shape: BoxShape.circle,
                                ),
                              );
                            }),
                          ),
                          // Missed dots
                          if (!round.isComplete)
                            Row(
                              children: List.generate(
                                  round.missedCount.clamp(0, 8),
                                  (i) => Container(
                                        margin:
                                            const EdgeInsets.only(right: 4),
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: AppTheme.error
                                              .withValues(alpha: 0.25),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: AppTheme.error
                                                  .withValues(alpha: 0.5)),
                                        ),
                                      )),
                            ),
                          const SizedBox(width: 8),
                          Text(
                            '${round.scans.length}/${round.requiredCount} gates',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Row(children: [
                            const Icon(Icons.timer_rounded,
                                size: 12, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Text(round.roundDuration,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500)),
                          ]),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Gate details
              AnimatedCrossFade(
                firstChild: _buildGateDetails(round),
                secondChild: const SizedBox.shrink(),
                crossFadeState: _isExpanded.value
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                duration: const Duration(milliseconds: 250),
              ),
            ],
          ),
        ));
  }

  Widget _buildGateDetails(ScanRoundGroup round) {
    const colors = [
      Color(0xFF1565C0),
      Color(0xFF2E7D32),
      Color(0xFFE65100),
      Color(0xFF6A1B9A),
      Color(0xFFC62828),
      Color(0xFF00838F),
      Color(0xFF4527A0),
      Color(0xFF558B2F),
    ];

    final sortedScans = List<ScanLogModel>.from(round.scans)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));

    final items = <Widget>[];

    // When showMissedOnly, skip scanned gates — show only missed tiles
    if (!showMissedOnly) {
      for (int i = 0; i < sortedScans.length; i++) {
        final scan = sortedScans[i];
        final color = colors[i % colors.length];
        final isOnTime = scan.status.trim().toLowerCase() == 'ontime';

        if (i > 0) {
          final gap = scan.scannedAt.difference(sortedScans[i - 1].scannedAt);
          items.add(_ScanGapConnector(gap: gap));
        }

        items.add(_ScanDetailTile(
          scan: scan,
          index: i,
          color: color,
          isOnTime: isOnTime,
        ));
      }
    }

    // ── Missed gates ─────────────────────────────────
    if (!round.isComplete && round.missedCount > 0) {
      // Only add gap connector when scanned tiles are also visible above
      if (!showMissedOnly && sortedScans.isNotEmpty) {
        items.add(const _ScanGapConnector(gap: null));
      }
      for (int m = 0; m < round.missedCount; m++) {
        if (m > 0) items.add(const _ScanGapConnector(gap: null));
        items.add(_ScanMissedTile(
            index: showMissedOnly ? m : sortedScans.length + m));
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items,
      ),
    );
  }
}

// ── Gap connector — vertical progress line with time-diff pill ────────
class _ScanGapConnector extends StatelessWidget {
  final Duration? gap;
  const _ScanGapConnector({this.gap});

  @override
  Widget build(BuildContext context) {
    final label = gap != null ? _fmt(gap!) : null;
    final gapColor = gap == null
        ? AppTheme.error
        : gap!.inMinutes < 5
            ? AppTheme.success
            : gap!.inMinutes < 15
                ? AppTheme.warning
                : AppTheme.error;

    // dot diameter = 32 → centre at 16; line width = 2 → centred in 32px box
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          // ── Progress line segment ─────────────────────
          SizedBox(
            width: 32,
            child: Center(
              child: Container(
                width: 2,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      gapColor.withValues(alpha: 0.5),
                      gapColor.withValues(alpha: 0.2),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // ── Time-diff pill ────────────────────────────
          if (label != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: gapColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: gapColor.withValues(alpha: 0.35)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.timer_outlined, size: 12, color: gapColor),
                const SizedBox(width: 4),
                Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: gapColor)),
              ]),
            )
          else
            Text('No scan',
                style: TextStyle(
                    fontSize: 10,
                    color: gapColor.withValues(alpha: 0.7),
                    fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  static String _fmt(Duration d) {
    final s = d.inSeconds.abs();
    if (s < 60) return '${s}s';
    final m = s ~/ 60;
    final rem = s % 60;
    return rem == 0 ? '${m}m' : '${m}m ${rem}s';
  }
}

// ── Scanned gate tile — dot + card layout ────────────────────────────
class _ScanDetailTile extends StatelessWidget {
  final ScanLogModel scan;
  final int index;
  final Color color;
  final bool isOnTime;

  const _ScanDetailTile({
    required this.scan,
    required this.index,
    required this.color,
    required this.isOnTime,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isOnTime ? AppTheme.success : AppTheme.warning;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Timeline dot ──────────────────────────────
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text('${index + 1}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),

        // ── Card ─────────────────────────────────────
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(scan.position,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: color)),
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(Icons.access_time_rounded,
                            size: 11,
                            color: AppTheme.textSecondary
                                .withValues(alpha: 0.8)),
                        const SizedBox(width: 3),
                        Text(DateFormat('hh:mm a').format(scan.scannedAt),
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textSecondary)),
                      ]),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    isOnTime
                        ? Icons.check_circle_rounded
                        : Icons.schedule_rounded,
                    size: 12,
                    color: statusColor,
                  ),
                  const SizedBox(width: 4),
                  Text(isOnTime ? 'On Time' : 'Late',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor)),
                ]),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// ── Missed gate tile — dashed circle + card layout ────────────────────
class _ScanMissedTile extends StatelessWidget {
  final int index;
  const _ScanMissedTile({required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Dashed circle dot ─────────────────────────
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppTheme.error.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(
                color: AppTheme.error.withValues(alpha: 0.5), width: 2),
          ),
          child: Center(
            child: Icon(Icons.close_rounded,
                size: 14, color: AppTheme.error.withValues(alpha: 0.7)),
          ),
        ),
        const SizedBox(width: 10),

        // ── Card ─────────────────────────────────────
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: AppTheme.error.withValues(alpha: 0.18)),
            ),
            child: Row(children: [
              const Expanded(
                child: Text('Gate not scanned',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                        fontStyle: FontStyle.italic)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: AppTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.close_rounded, size: 12, color: AppTheme.error),
                  SizedBox(width: 4),
                  Text('Missed',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.error)),
                ]),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
