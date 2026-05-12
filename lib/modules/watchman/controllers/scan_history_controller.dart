import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';

class ScanRoundGroup {
  final String roundId;
  final List<ScanLogModel> scans;
  final DateTime startedAt;
  final int requiredCount;
  // true = this round has no scan logs (watchman never showed up)
  final bool isVirtualMissed;
  // slot label for virtual missed rounds
  final String? slotLabel;

  ScanRoundGroup({
    required this.roundId,
    required this.scans,
    required this.startedAt,
    required this.requiredCount,
    this.isVirtualMissed = false,
    this.slotLabel,
  });

  bool get isComplete =>
      requiredCount > 0 ? scans.length >= requiredCount : scans.isNotEmpty;

  int get onTimeCount =>
      scans.where((s) => s.status.trim().toLowerCase() == 'ontime').length;

  int get lateCount =>
      scans.where((s) => s.status.trim().toLowerCase() == 'late').length;

  int get missedCount =>
      isComplete ? 0 : (requiredCount - scans.length).clamp(0, 999);

  String get overallStatus {
    if (scans.isEmpty) return 'incomplete';
    if (!isComplete) return 'incomplete';
    if (lateCount == 0) return 'ontime';
    if (onTimeCount == 0) return 'late';
    return 'mixed';
  }

  ScanLogModel? getScanForPosition(int positionIndex) =>
      scans.firstWhereOrNull((s) => s.positionIndex == positionIndex);

  String get roundDuration {
    if (scans.length < 2) return '—';
    final sorted = List<ScanLogModel>.from(scans)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
    final diff = sorted.last.scannedAt.difference(sorted.first.scannedAt);
    if (diff.inMinutes < 1) return '${diff.inSeconds}s';
    return '${diff.inMinutes}m ${diff.inSeconds % 60}s';
  }
}

class ScanHistoryController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final List<ScanRoundGroup> _allRounds = [];
  final RxList<ScanRoundGroup> roundGroups = <ScanRoundGroup>[].obs;

  final RxBool isLoading = false.obs;

  final Rx<DateTime?> fromDate = Rx<DateTime?>(null);
  final Rx<DateTime?> toDate = Rx<DateTime?>(null);
  final RxBool isDateFiltered = false.obs;

  final RxString selectedStatus = 'all'.obs;

  // Active schedules for this watchman (used to generate missed rounds)
  final List<ScheduleModel> _schedules = [];
  // All schedule required counts (active + inactive)
  final Map<String, int> _allScheduleRequiredCounts = {};

  bool _loaded = false;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  String get watchmanId => _authService.currentUser.value?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    _startWhenReady();
  }

  void _startWhenReady() {
    if (_authService.currentUser.value != null) {
      _loadSchedulesThenListen();
    } else {
      ever(_authService.currentUser, (UserModel? user) {
        if (user != null && !_loaded) {
          _loaded = true;
          _loadSchedulesThenListen();
        }
      });
    }
  }

  Future<void> _loadSchedulesThenListen() async {
    _loaded = true;
    isLoading.value = true;
    try {
      final schedules = await _firebaseService.getSchedulesForWatchman(
          buildingId, watchmanId);
      _schedules
        ..clear()
        ..addAll(schedules);

      final allCounts =
          await _firebaseService.getAllScheduleRequiredCounts(buildingId);
      _allScheduleRequiredCounts
        ..clear()
        ..addAll(allCounts);

      debugPrint('✅ ScanHistory: ${schedules.length} schedules, '
          '${allCounts.length} schedule counts, buildingId=$buildingId');
    } catch (e) {
      debugPrint('❌ Load schedules error: $e');
    }
    _listenLogs();
  }

  void _listenLogs() {
    _firebaseService
        .getScanLogsStream(buildingId, watchmanId: watchmanId)
        .listen(
      (logs) {
        debugPrint(
            '✅ ScanHistory: ${logs.length} logs for watchmanId=$watchmanId');
        _groupByRound(logs);
        isLoading.value = false;
      },
      onError: (e) {
        debugPrint('❌ Scan history error: $e');
        isLoading.value = false;
      },
    );
  }

  void _groupByRound(List<ScanLogModel> logs) {
    final Map<String, List<ScanLogModel>> grouped = {};
    for (final log in logs) {
      if (log.roundId.isEmpty) continue;
      grouped.putIfAbsent(log.roundId, () => []).add(log);
    }

    final List<ScanRoundGroup> groups = [];

    // ── Real rounds from scan logs ──────────────────────────────────
    for (final entry in grouped.entries) {
      final roundScans = entry.value;
      roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));

      groups.add(ScanRoundGroup(
        roundId: entry.key,
        scans: roundScans,
        startedAt: roundScans
            .map((s) => s.scannedAt)
            .reduce((a, b) => a.isBefore(b) ? a : b),
        requiredCount: _getRequiredCount(roundScans),
      ));
    }

    // ── Virtual missed rounds from expired slots with no scan data ──
    _addMissedRounds(groups);

    groups.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _allRounds
      ..clear()
      ..addAll(groups);

    debugPrint('✅ ScanHistory: ${groups.length} total rounds '
        '(${groups.where((g) => g.isVirtualMissed).length} virtual missed)');
    _applyFilters();
  }

  /// Generates virtual missed rounds only for:
  ///  - Schedules explicitly assigned to THIS watchman (watchmanId matches)
  ///  - Slots that ended AFTER the schedule was created
  ///  - At most 7 days back (not 30, to avoid false history)
  void _addMissedRounds(List<ScanRoundGroup> groups) {
    final now = DateTime.now();

    // Include schedules assigned to this watchman AND unassigned ones
    // (watchmanId == null means the schedule applies to all watchmen).
    final mySchedules = _schedules
        .where((s) => s.watchmanId == watchmanId || s.watchmanId == null)
        .toList();

    for (int dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final date = now.subtract(Duration(days: dayOffset));
      final dayShort = _dayShort(date);
      final dayStart = DateTime(date.year, date.month, date.day);

      for (final schedule in mySchedules) {
        // Skip if the schedule didn't exist on this date yet
        if (dayStart.isBefore(
            DateTime(schedule.createdAt.year, schedule.createdAt.month,
                schedule.createdAt.day))) {
          continue;
        }

        if (!schedule.weekdays.contains(dayShort)) continue;

        final required = schedule.requiredScanCount > 0
            ? schedule.requiredScanCount
            : schedule.requiredQRIds.length;
        if (required == 0) continue;

        for (final slot in schedule.slots) {
          final slotStart = _slotDateTime(slot.startTime, date);
          final slotEnd = _slotDateTime(slot.endTime, date);
          final graceStart =
              slotStart.subtract(Duration(minutes: slot.gracePeriodMinutes));

          // Only slots that have completely ended
          if (now.isBefore(slotEnd)) continue;

          // Use graceStart so scans done within the grace period correctly
          // suppress a virtual missed entry.
          final hasRealRound = groups.any((g) =>
              !g.isVirtualMissed &&
              g.scans.isNotEmpty &&
              !g.startedAt.isBefore(graceStart) &&
              !g.startedAt.isAfter(slotEnd));

          if (!hasRealRound) {
            final virtualId =
                'missed_${schedule.id}_${slot.startTime}_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

            if (groups.any((g) => g.roundId == virtualId)) continue;

            groups.add(ScanRoundGroup(
              roundId: virtualId,
              scans: const [],
              startedAt: slotStart,
              requiredCount: required,
              isVirtualMissed: true,
              slotLabel: '${slot.startTime} – ${slot.endTime}',
            ));
          }
        }
      }
    }
  }

  int _getRequiredCount(List<ScanLogModel> roundScans) {
    if (roundScans.isEmpty) return 0;
    final scheduleId = roundScans.first.scheduleId;
    if (scheduleId.isNotEmpty) {
      final schedule = _schedules.firstWhereOrNull((s) => s.id == scheduleId);
      if (schedule != null) {
        final count = schedule.requiredScanCount > 0
            ? schedule.requiredScanCount
            : schedule.requiredQRIds.length;
        if (count > 0) return count;
      }
      final count = _allScheduleRequiredCounts[scheduleId];
      if (count != null && count > 0) return count;
    }
    return roundScans.length;
  }

  void _applyFilters() {
    List<ScanRoundGroup> result = List.from(_allRounds);

    if (isDateFiltered.value &&
        fromDate.value != null &&
        toDate.value != null) {
      final from = fromDate.value!;
      final to = toDate.value!;
      result = result
          .where((r) =>
              !r.startedAt.isBefore(from) && !r.startedAt.isAfter(to))
          .toList();
    }

    switch (selectedStatus.value) {
      case 'completed':
        result = result.where((r) => r.isComplete).toList();
        break;
      case 'late':
        result = result.where((r) => r.lateCount > 0).toList();
        break;
      case 'missed':
        result = result.where((r) => !r.isComplete).toList();
        break;
      case 'ontime':
        result = result.where((r) => r.onTimeCount > 0).toList();
        break;
    }

    roundGroups.assignAll(result);
    debugPrint(
        '✅ ScanHistory filter=${selectedStatus.value}: ${result.length} rounds');
  }

  void setStatusFilter(String status) {
    selectedStatus.value = status;
    _applyFilters();
  }

  void setDateFilter(DateTime from, DateTime to) {
    fromDate.value = from;
    toDate.value = DateTime(to.year, to.month, to.day, 23, 59, 59);
    isDateFiltered.value = true;
    _applyFilters();
  }

  void clearDateFilter() {
    fromDate.value = null;
    toDate.value = null;
    isDateFiltered.value = false;
    _applyFilters();
  }

  DateTime _slotDateTime(String timeStr, DateTime date) {
    final parts = timeStr.split(':');
    return DateTime(date.year, date.month, date.day, int.parse(parts[0]),
        int.parse(parts[1]));
  }

  String _dayShort(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  int get totalRounds => roundGroups.length;
  int get completedRounds => roundGroups.where((r) => r.isComplete).length;
  int get totalScans => roundGroups.expand((r) => r.scans).length;
  int get onTimeScans => roundGroups
      .expand((r) => r.scans)
      .where((s) => s.status.trim().toLowerCase() == 'ontime')
      .length;
  int get lateScans => roundGroups
      .expand((r) => r.scans)
      .where((s) => s.status.trim().toLowerCase() == 'late')
      .length;
  double get complianceRate =>
      totalScans == 0 ? 0.0 : (onTimeScans / totalScans) * 100;
}
