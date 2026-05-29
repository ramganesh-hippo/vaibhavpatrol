import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../modules/owner/controllers/scan_logs_controller.dart';
import '../../data/models/app_models.dart';
import '../../widgets/common_widgets.dart';

class WebScanLogsView extends StatelessWidget {
  const WebScanLogsView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ScanLogsController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Date picker bar ──────────────────────────────
        _buildTopBar(context, ctrl),
        // ── Clickable stats ──────────────────────────────
        _buildSummaryBar(ctrl),
        // ── Filter tabs (Active / All / Deleted) ─────────
        _buildFilterTabs(ctrl),
        // ── Watchman filter chips ────────────────────────
        _buildWatchmanFilter(ctrl),
        // ── Status tabs ──────────────────────────────────
        _buildStatusTabs(ctrl),
        // ── Date filter banner ───────────────────────────
        _buildDateBanner(ctrl),
        // ── Round cards list ─────────────────────────────
        Expanded(
          child: Obx(() {
            if (ctrl.isLoading.value) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: 4,
                itemBuilder: (_, i) => const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: ShimmerLoader(height: 160),
                ),
              );
            }
            if (ctrl.filteredRoundGroups.isEmpty) {
              return EmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'No Scan Records',
                subtitle: ctrl.isDateFiltered.value
                    ? 'No records for selected date range'
                    : 'Scan records will appear here',
              );
            }
            final showMissedOnly = ctrl.selectedStatus.value == 'missed';
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  itemCount: ctrl.filteredRoundGroups.length,
                  itemBuilder: (_, i) => _RoundCard(
                    round: ctrl.filteredRoundGroups[i],
                    showMissedOnly: showMissedOnly,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Top bar with date picker ───────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context, ScanLogsController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(
        children: [
          const Icon(Icons.assessment_rounded,
              color: AppTheme.primary, size: 18),
          const SizedBox(width: 8),
          const Text('Scan Reports',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const Spacer(),
          Obx(() {
            if (ctrl.isDateFiltered.value) {
              return TextButton.icon(
                onPressed: ctrl.clearDateFilter,
                icon: const Icon(Icons.close_rounded,
                    size: 14, color: AppTheme.error),
                label: const Text('Clear Filter',
                    style: TextStyle(fontSize: 12, color: AppTheme.error)),
              );
            }
            return const SizedBox.shrink();
          }),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _showDateFilter(context, ctrl),
            icon: const Icon(Icons.date_range_rounded, size: 16),
            label: const Text('Date Range', style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Date filter banner ─────────────────────────────────────────────────────

  Widget _buildDateBanner(ScanLogsController ctrl) {
    return Obx(() {
      if (!ctrl.isDateFiltered.value) return const SizedBox.shrink();
      final from = ctrl.fromDate.value;
      final to = ctrl.toDate.value;
      return Container(
        color: AppTheme.primary.withValues(alpha: 0.08),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.filter_list_rounded,
                color: AppTheme.primary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Filtered: ${from != null ? DateFormat('dd MMM').format(from) : ''}'
                ' — ${to != null ? DateFormat('dd MMM yyyy').format(to) : ''}',
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12),
              ),
            ),
            GestureDetector(
              onTap: ctrl.clearDateFilter,
              child: const Row(children: [
                Icon(Icons.close_rounded, color: AppTheme.primary, size: 16),
                SizedBox(width: 4),
                Text('Clear',
                    style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ],
        ),
      );
    });
  }

  // ── Clickable stats bar ────────────────────────────────────────────────────

  Widget _buildSummaryBar(ScanLogsController ctrl) {
    return Container(
      color: AppTheme.primary.withValues(alpha: 0.04),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      child: Obx(() {
        final status = ctrl.selectedStatus.value;
        return Row(children: [
          _miniStat(ctrl, 'Rounds', '${ctrl.totalRounds}', AppTheme.primary,
              'all', status),
          _divider(),
          _miniStat(ctrl, 'Complete', '${ctrl.completedRounds}',
              AppTheme.success, 'completed', status),
          _divider(),
          _miniStat(ctrl, 'On-Time', '${ctrl.onTimeScans}', AppTheme.accent,
              'ontime', status),
          _divider(),
          _miniStat(ctrl, 'Late', '${ctrl.lateScans}', AppTheme.warning, 'late',
              status),
          _divider(),
          _miniStat(ctrl, 'Rate', '${ctrl.complianceRate.toStringAsFixed(0)}%',
              AppTheme.success, 'ontime', status),
        ]);
      }),
    );
  }

  Widget _miniStat(ScanLogsController ctrl, String label, String value,
      Color color, String filterKey, String currentStatus) {
    final isSelected = currentStatus == filterKey;
    return Expanded(
      child: GestureDetector(
        onTap: () => ctrl.setStatusFilter(filterKey),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color:
                isSelected ? color.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(children: [
            Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppTheme.textSecondary)),
            if (isSelected)
              Container(
                height: 2,
                width: 18,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(1)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _divider() => Container(height: 28, width: 1, color: AppTheme.divider);

  // ── Filter tabs (Active / All / Deleted) ──────────────────────────────────

  Widget _buildFilterTabs(ScanLogsController ctrl) {
    return Center(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
        child: Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _filterTab(ctrl, 'Active Watchmen', 'active', AppTheme.success),
                const SizedBox(width: 8),
                _filterTab(ctrl, 'All Records', 'all', AppTheme.primary),
                const SizedBox(width: 8),
                if (ctrl.deletedWatchmanRounds > 0)
                  _filterTab(ctrl, 'Deleted (${ctrl.deletedWatchmanRounds})',
                      'deleted', AppTheme.error),
              ]),
            )),
      ),
    );
  }

  Widget _filterTab(
      ScanLogsController ctrl, String label, String filter, Color color) {
    return Obx(() {
      final isSelected = ctrl.selectedFilter.value == filter &&
          ctrl.selectedWatchman.value == null;
      return GestureDetector(
        onTap: () => ctrl.setFilter(filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isSelected ? color : AppTheme.divider),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                  color: isSelected ? Colors.white : AppTheme.textSecondary)),
        ),
      );
    });
  }

  // ── Watchman filter chips ─────────────────────────────────────────────────

  Widget _buildWatchmanFilter(ScanLogsController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppTheme.divider))),
      child: Row(children: [
        const Icon(Icons.person_search_rounded,
            size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _watchmanChip(ctrl, 'All', null),
                  ...ctrl.activeWatchmen
                      .map((w) => _watchmanChip(ctrl, w.name, w)),
                ]),
              )),
        ),
      ]),
    );
  }

  Widget _watchmanChip(
      ScanLogsController ctrl, String label, UserModel? watchman) {
    return Obx(() {
      final selected = ctrl.selectedWatchman.value?.uid == watchman?.uid;
      return GestureDetector(
        onTap: () => ctrl.filterByWatchman(watchman),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? AppTheme.primary : AppTheme.divider),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                  color: selected ? Colors.white : AppTheme.textSecondary)),
        ),
      );
    });
  }

  // ── Status tabs ───────────────────────────────────────────────────────────

  Widget _buildStatusTabs(ScanLogsController ctrl) {
    const tabs = [
      ('all', 'All', Icons.list_rounded, AppTheme.primary),
      ('completed', 'Completed', Icons.check_circle_rounded, AppTheme.success),
      ('late', 'Late', Icons.timer_off_rounded, AppTheme.warning),
      ('missed', 'Missed', Icons.cancel_rounded, AppTheme.error),
    ];
    return Center(
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 10),
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppTheme.divider))),
        child: Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: tabs.map((t) {
                  final (value, label, icon, color) = t;
                  final selected = ctrl.selectedStatus.value == value;
                  return GestureDetector(
                    onTap: () => ctrl.setStatusFilter(value),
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
                            size: 14, color: selected ? Colors.white : color),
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
      ),
    );
  }

  // ── Date range picker ─────────────────────────────────────────────────────

  Future<void> _showDateFilter(
      BuildContext context, ScanLogsController ctrl) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: ctrl.fromDate.value != null && ctrl.toDate.value != null
          ? DateTimeRange(start: ctrl.fromDate.value!, end: ctrl.toDate.value!)
          : null,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      await ctrl.loadByDateRange(
        picked.start,
        picked.end.add(const Duration(days: 1)),
      );
    }
  }
}

// ─── Round Card ───────────────────────────────────────────────────────────────

class _RoundCard extends StatelessWidget {
  final ScanRoundGroup round;
  final bool showMissedOnly;
  const _RoundCard({required this.round, this.showMissedOnly = false});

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
      case 'incomplete':
        statusColor = AppTheme.error;
        statusIcon = Icons.cancel_rounded;
        statusLabel = 'Incomplete';
        break;
      default:
        statusColor = AppTheme.accent;
        statusIcon = Icons.info_rounded;
        statusLabel = 'Mixed';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: round.isWatchmanDeleted
                ? Colors.grey[300]!
                : statusColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
              color: statusColor.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: round.isWatchmanDeleted
                  ? Colors.grey[50]
                  : statusColor.withValues(alpha: 0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Stack(children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: round.isWatchmanDeleted
                        ? Colors.grey[200]
                        : statusColor.withValues(alpha: 0.15),
                    child: Text(
                      round.watchmanName.isNotEmpty
                          ? round.watchmanName[0].toUpperCase()
                          : 'W',
                      style: TextStyle(
                          color: round.isWatchmanDeleted
                              ? Colors.grey[500]
                              : statusColor,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (round.isWatchmanDeleted)
                    Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                              color: Colors.grey[500],
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 1.5)),
                          child: const Icon(Icons.close_rounded,
                              size: 8, color: Colors.white),
                        )),
                ]),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(round.watchmanName,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: round.isWatchmanDeleted
                                    ? Colors.grey[500]
                                    : AppTheme.textPrimary)),
                        if (round.isWatchmanDeleted) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8)),
                            child: const Text('Deleted',
                                style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ]),
                      if (round.locationName.isNotEmpty)
                        Row(children: [
                          const Icon(Icons.location_on_rounded,
                              size: 11, color: AppTheme.textSecondary),
                          const SizedBox(width: 2),
                          Text(round.locationName,
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                        ]),
                      Text(
                          DateFormat('dd MMM yyyy · hh:mm a')
                              .format(round.startedAt),
                          style: TextStyle(
                              fontSize: 11,
                              color: round.isWatchmanDeleted
                                  ? Colors.grey[400]
                                  : AppTheme.textSecondary)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(
                        label: statusLabel,
                        color:
                            round.isWatchmanDeleted ? Colors.grey : statusColor,
                        icon: statusIcon),
                    const SizedBox(height: 4),
                    Text(round.roundDuration,
                        style: const TextStyle(
                            fontSize: 10, color: AppTheme.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          // Timeline
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: _buildScanTimeline(round),
          ),
        ],
      ),
    );
  }

  static const _colors = [
    Color(0xFF1565C0),
    Color(0xFF2E7D32),
    Color(0xFFE65100),
    Color(0xFF6A1B9A),
    Color(0xFFC62828),
    Color(0xFF00838F),
  ];

  Widget _buildScanTimeline(ScanRoundGroup round) {
    final sortedScans = List<ScanLogModel>.from(round.scans)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
    final items = <Widget>[];

    if (!showMissedOnly) {
      for (int i = 0; i < sortedScans.length; i++) {
        final scan = sortedScans[i];
        final color = round.isWatchmanDeleted
            ? Colors.grey[400]!
            : _colors[i % _colors.length];
        final isOnTime = scan.status.trim().toLowerCase() == 'ontime';
        if (i > 0) {
          items.add(_GapConnector(
              gap: scan.scannedAt.difference(sortedScans[i - 1].scannedAt)));
        }
        items.add(_ScanTile(
          scan: scan,
          index: i,
          color: color,
          isOnTime: isOnTime,
          isDeleted: round.isWatchmanDeleted,
        ));
      }
    }

    if (!round.isComplete && round.missedCount > 0) {
      if (!showMissedOnly && sortedScans.isNotEmpty) {
        items.add(const _GapConnector(gap: null));
      }
      for (int m = 0; m < round.missedCount; m++) {
        if (m > 0) items.add(const _GapConnector(gap: null));
        items.add(
            _MissedTile(index: showMissedOnly ? m : sortedScans.length + m));
      }
    }

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: items);
  }
}

// ─── Gap Connector ────────────────────────────────────────────────────────────

class _GapConnector extends StatelessWidget {
  final Duration? gap;
  const _GapConnector({this.gap});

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

    return SizedBox(
      height: 48,
      child: Row(children: [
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
      ]),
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

// ─── Scan Tile ────────────────────────────────────────────────────────────────

class _ScanTile extends StatelessWidget {
  final ScanLogModel scan;
  final int index;
  final Color color;
  final bool isOnTime;
  final bool isDeleted;

  const _ScanTile({
    required this.scan,
    required this.index,
    required this.color,
    required this.isOnTime,
    required this.isDeleted,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = isDeleted ? Colors.grey[400]! : color;
    final statusColor = isDeleted
        ? Colors.grey
        : (isOnTime ? AppTheme.success : AppTheme.warning);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: dotColor.withValues(alpha: 0.35),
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
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dotColor.withValues(alpha: 0.2)),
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
                              color: dotColor)),
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(Icons.access_time_rounded,
                            size: 11,
                            color:
                                AppTheme.textSecondary.withValues(alpha: 0.8)),
                        const SizedBox(width: 3),
                        Text(DateFormat('hh:mm a').format(scan.scannedAt),
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textSecondary)),
                      ]),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

// ─── Missed Tile ──────────────────────────────────────────────────────────────

class _MissedTile extends StatelessWidget {
  final int index;
  const _MissedTile({required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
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
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.18)),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
