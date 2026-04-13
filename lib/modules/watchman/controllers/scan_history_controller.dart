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

  ScanRoundGroup({
    required this.roundId,
    required this.scans,
    required this.startedAt,
    required this.requiredCount,
  });

  bool get isComplete => scans.length >= requiredCount && requiredCount > 0;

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

  // All rounds (unfiltered)
  final List<ScanRoundGroup> _allRounds = [];
  // Displayed rounds (after date filter)
  final RxList<ScanRoundGroup> roundGroups = <ScanRoundGroup>[].obs;

  final RxBool isLoading = false.obs;

  // ✅ Date filter state
  final Rx<DateTime?> fromDate = Rx<DateTime?>(null);
  final Rx<DateTime?> toDate = Rx<DateTime?>(null);
  final RxBool isDateFiltered = false.obs;

  final List<ScheduleModel> _schedules = [];

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  String get watchmanId => _authService.currentUser.value?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    _loadSchedulesThenListen();
  }

  Future<void> _loadSchedulesThenListen() async {
    isLoading.value = true;
    try {
      final schedules = await _firebaseService.getSchedulesForWatchman(
          buildingId, watchmanId);
      _schedules.assignAll(schedules);
    } catch (e) {
      debugPrint('❌ Load schedules: $e');
    }
    _listenLogs();
  }

  void _listenLogs() {
    _firebaseService
        .getScanLogsStream(buildingId, watchmanId: watchmanId)
        .listen(
      (logs) {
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
      grouped.putIfAbsent(log.roundId, () => []).add(log);
    }

    final List<ScanRoundGroup> groups = [];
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

    groups.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _allRounds
      ..clear()
      ..addAll(groups);

    // Apply current filter
    _applyDateFilter();
  }

  int _getRequiredCount(List<ScanLogModel> roundScans) {
    if (roundScans.isEmpty) return 0;
    final scheduleId = roundScans.first.scheduleId;
    if (scheduleId.isNotEmpty) {
      final schedule = _schedules.firstWhereOrNull((s) => s.id == scheduleId);
      if (schedule != null && schedule.requiredScanCount > 0) {
        return schedule.requiredScanCount;
      }
    }
    return roundScans.length;
  }

  // ✅ Apply date filter to _allRounds → roundGroups
  void _applyDateFilter() {
    if (!isDateFiltered.value ||
        fromDate.value == null ||
        toDate.value == null) {
      roundGroups.assignAll(_allRounds);
      return;
    }

    final from = fromDate.value!;
    final to = toDate.value!;

    final filtered = _allRounds.where((r) {
      return r.startedAt.isAfter(from) && r.startedAt.isBefore(to);
    }).toList();

    roundGroups.assignAll(filtered);
  }

  // ✅ Set date range filter
  void setDateFilter(DateTime from, DateTime to) {
    fromDate.value = from;
    // to = end of selected day
    toDate.value = DateTime(to.year, to.month, to.day, 23, 59, 59);
    isDateFiltered.value = true;
    _applyDateFilter();
  }

  // ✅ Clear date filter
  void clearDateFilter() {
    fromDate.value = null;
    toDate.value = null;
    isDateFiltered.value = false;
    _applyDateFilter();
  }

  // ── Stats (based on filtered roundGroups) ──────────────────────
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
