import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';

class ScanRoundGroup {
  final String roundId;
  final String watchmanId;
  final String watchmanName;
  final String locationName;
  final bool isWatchmanDeleted;
  final List<ScanLogModel> scans;
  final DateTime startedAt;
  final int totalRequired;
  // true = this round has no scan logs (watchman never showed up)
  final bool isVirtualMissed;
  final String? slotLabel;

  ScanRoundGroup({
    required this.roundId,
    required this.watchmanId,
    required this.watchmanName,
    required this.locationName,
    required this.isWatchmanDeleted,
    required this.scans,
    required this.startedAt,
    required this.totalRequired,
    this.isVirtualMissed = false,
    this.slotLabel,
  });

  bool get isComplete => totalRequired > 0
      ? scans.length >= totalRequired
      : scans.isNotEmpty;

  int get missedCount =>
      isComplete ? 0 : (totalRequired - scans.length).clamp(0, 999);

  int get onTimeCount =>
      scans.where((s) => s.status.trim().toLowerCase() == 'ontime').length;

  int get lateCount =>
      scans.where((s) => s.status.trim().toLowerCase() == 'late').length;

  String get overallStatus {
    if (!isComplete) return 'incomplete';
    if (lateCount == 0) return 'ontime';
    if (onTimeCount == 0) return 'late';
    return 'mixed';
  }

  ScanLogModel? getScanForPosition(int i) =>
      scans.firstWhereOrNull((s) => s.positionIndex == i);

  String get roundDuration {
    if (scans.length < 2) return '—';
    final sorted = List<ScanLogModel>.from(scans)
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
    final diff = sorted.last.scannedAt.difference(sorted.first.scannedAt);
    if (diff.inMinutes < 1) return '${diff.inSeconds}s';
    return '${diff.inMinutes}m ${diff.inSeconds % 60}s';
  }
}

class ScanLogsController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final RxList<ScanLogModel> logs = <ScanLogModel>[].obs;
  final RxList<ScanRoundGroup> roundGroups = <ScanRoundGroup>[].obs;
  final RxList<ScanRoundGroup> filteredRoundGroups = <ScanRoundGroup>[].obs;
  final RxList<UserModel> activeWatchmen = <UserModel>[].obs;
  final RxBool isLoading = false.obs;
  final Rx<UserModel?> selectedWatchman = Rx<UserModel?>(null);
  final RxString selectedFilter = 'all'.obs;

  final RxString selectedStatus = 'all'.obs;

  final Rx<DateTime?> fromDate = Rx<DateTime?>(null);
  final Rx<DateTime?> toDate = Rx<DateTime?>(null);
  final RxBool isDateFiltered = false.obs;

  final Map<String, int> _scheduleRequiredCount = {};
  // Store full schedule objects for virtual missed round generation
  final List<ScheduleModel> _allSchedules = [];

  bool _loaded = false;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  @override
  void onInit() {
    super.onInit();
    _startWhenReady();
  }

  void _startWhenReady() {
    if (_authService.currentUser.value != null) {
      _loadAll();
    } else {
      ever(_authService.currentUser, (UserModel? user) {
        if (user != null && !_loaded) {
          _loaded = true;
          _loadAll();
        }
      });
    }
  }

  Future<void> _loadAll() async {
    _loaded = true;
    isLoading.value = true;
    try {
      await Future.wait([
        _loadActiveWatchmen(),
        _loadSchedules(),
      ]);
      _listenLogs();
    } catch (e) {
      debugPrint('❌ ScanLogsController _loadAll error: $e');
      isLoading.value = false;
    }
  }

  Future<void> _loadActiveWatchmen() async {
    try {
      final list = await _firebaseService.getWatchmen(buildingId);
      activeWatchmen.assignAll(list);
      debugPrint('✅ Loaded ${list.length} watchmen for buildingId=$buildingId');
    } catch (e) {
      debugPrint('❌ Load watchmen error: $e');
    }
  }

  Future<void> _loadSchedules() async {
    try {
      final allCounts =
          await _firebaseService.getAllScheduleRequiredCounts(buildingId);
      _scheduleRequiredCount
        ..clear()
        ..addAll(allCounts);

      // Also store full schedule objects for missed round generation
      final schedules =
          await _firebaseService.getAllActiveSchedules(buildingId);
      _allSchedules
        ..clear()
        ..addAll(schedules);

      debugPrint(
          '✅ Loaded ${allCounts.length} schedule counts, ${schedules.length} active schedules');
    } catch (e) {
      debugPrint('❌ Load schedules error: $e');
    }
  }

  void _listenLogs() {
    _firebaseService.getScanLogsStream(buildingId, limit: 1000).listen(
      (list) {
        debugPrint(
            '✅ Scan logs received: ${list.length} for buildingId=$buildingId');
        logs.assignAll(list);
        _groupByRound(list);
        isLoading.value = false;
      },
      onError: (e) {
        debugPrint('❌ Scan logs stream error: $e');
        isLoading.value = false;
      },
    );
  }

  Future<void> loadByDateRange(DateTime from, DateTime to) async {
    isLoading.value = true;
    fromDate.value = from;
    toDate.value = to;
    isDateFiltered.value = true;
    try {
      final list =
          await _firebaseService.getScanLogsByDateRange(buildingId, from, to);
      logs.assignAll(list);
      _groupByRound(list);
    } catch (e) {
      debugPrint('❌ Load by date range error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void clearDateFilter() {
    fromDate.value = null;
    toDate.value = null;
    isDateFiltered.value = false;
    _listenLogs();
  }

  void _groupByRound(List<ScanLogModel> allLogs) {
    final Map<String, List<ScanLogModel>> grouped = {};
    for (final log in allLogs) {
      if (log.roundId.isEmpty) continue;
      grouped.putIfAbsent(log.roundId, () => []).add(log);
    }

    final List<ScanRoundGroup> groups = [];

    // ── Real rounds from scan logs ──────────────────────────────────
    for (final entry in grouped.entries) {
      final roundScans = entry.value;
      roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));

      final watchmanId = roundScans.first.watchmanId;
      final watchmanName = roundScans.first.watchmanName;
      final locationName = roundScans.first.locationName;

      final isDeleted = activeWatchmen.isNotEmpty &&
          !activeWatchmen.any((w) => w.uid == watchmanId);

      final scheduleId = roundScans.first.scheduleId;
      final required = scheduleId.isNotEmpty
          ? (_scheduleRequiredCount[scheduleId] ?? roundScans.length)
          : roundScans.length;

      groups.add(ScanRoundGroup(
        roundId: entry.key,
        watchmanId: watchmanId,
        watchmanName: watchmanName,
        locationName: locationName,
        isWatchmanDeleted: isDeleted,
        scans: roundScans,
        startedAt: roundScans
            .map((s) => s.scannedAt)
            .reduce((a, b) => a.isBefore(b) ? a : b),
        totalRequired: required,
      ));
    }

    // ── Virtual missed rounds for expired slots with no scan data ───
    if (!isDateFiltered.value) {
      _addMissedRounds(groups);
    }

    groups.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    roundGroups.assignAll(groups);
    debugPrint('✅ Grouped into ${groups.length} rounds '
        '(${groups.where((g) => g.isVirtualMissed).length} virtual missed)');
    _applyFilter();
  }

  /// Generates virtual missed rounds only for:
  ///  - Schedules with a specific watchman assigned (watchmanId != null)
  ///  - Slots that ended AFTER the schedule was created
  ///  - At most 7 days back
  void _addMissedRounds(List<ScanRoundGroup> groups) {
    final now = DateTime.now();

    for (int dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final date = now.subtract(Duration(days: dayOffset));
      final dayShort = _dayShort(date);
      final dayStart = DateTime(date.year, date.month, date.day);

      for (final schedule in _allSchedules) {
        // Skip if schedule didn't exist yet on this date
        if (dayStart.isBefore(DateTime(schedule.createdAt.year,
            schedule.createdAt.month, schedule.createdAt.day))) {
          continue;
        }

        if (!schedule.weekdays.contains(dayShort)) continue;

        final required = schedule.requiredScanCount > 0
            ? schedule.requiredScanCount
            : schedule.requiredQRIds.length;
        if (required == 0) continue;

        // Assigned schedule → check only that watchman.
        // Unassigned schedule (null) → check every active watchman.
        final watchmenToCheck = schedule.watchmanId != null
            ? [schedule.watchmanId!]
            : activeWatchmen.map((w) => w.uid).toList();

        if (watchmenToCheck.isEmpty) continue;

        for (final slot in schedule.slots) {
          final slotStart = _slotDateTime(slot.startTime, date);
          final slotEnd = _slotDateTime(slot.endTime, date);
          final graceStart =
              slotStart.subtract(Duration(minutes: slot.gracePeriodMinutes));

          // Only slots that have completely ended
          if (now.isBefore(slotEnd)) continue;

          for (final assignedWatchmanId in watchmenToCheck) {
            final watchman = activeWatchmen
                .firstWhereOrNull((w) => w.uid == assignedWatchmanId);
            final watchmanName = watchman?.name ?? 'Unknown';
            final isDeleted = activeWatchmen.isNotEmpty && watchman == null;

            // Use graceStart so grace-period scans suppress the missed entry.
            final hasRealRound = groups.any((g) =>
                !g.isVirtualMissed &&
                g.watchmanId == assignedWatchmanId &&
                g.scans.isNotEmpty &&
                !g.startedAt.isBefore(graceStart) &&
                !g.startedAt.isAfter(slotEnd));

            if (!hasRealRound) {
              final virtualId =
                  'missed_${schedule.id}_${assignedWatchmanId}_${slot.startTime}_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

              if (groups.any((g) => g.roundId == virtualId)) continue;

              groups.add(ScanRoundGroup(
                roundId: virtualId,
                watchmanId: assignedWatchmanId,
                watchmanName: watchmanName,
                locationName: schedule.locationName ?? '',
                isWatchmanDeleted: isDeleted,
                scans: const [],
                startedAt: slotStart,
                totalRequired: required,
                isVirtualMissed: true,
                slotLabel: '${slot.startTime} – ${slot.endTime}',
              ));
            }
          }
        }
      }
    }
  }

  void _applyFilter() {
    List<ScanRoundGroup> filtered;

    if (selectedWatchman.value != null) {
      filtered = roundGroups
          .where((g) => g.watchmanId == selectedWatchman.value!.uid)
          .toList();
    } else {
      switch (selectedFilter.value) {
        case 'active':
          filtered = roundGroups.where((g) => !g.isWatchmanDeleted).toList();
          break;
        case 'deleted':
          filtered = roundGroups.where((g) => g.isWatchmanDeleted).toList();
          break;
        default:
          filtered = List.from(roundGroups);
      }
    }

    switch (selectedStatus.value) {
      case 'completed':
        filtered = filtered.where((g) => g.isComplete).toList();
        break;
      case 'late':
        filtered = filtered.where((g) => g.lateCount > 0).toList();
        break;
      case 'missed':
        filtered = filtered.where((g) => !g.isComplete).toList();
        break;
      case 'ontime':
        filtered = filtered.where((g) => g.onTimeCount > 0).toList();
        break;
    }

    filteredRoundGroups.assignAll(filtered);
    debugPrint(
        '✅ Filtered: ${filtered.length} rounds (filter=${selectedFilter.value}, status=${selectedStatus.value})');
  }

  void filterByWatchman(UserModel? watchman) {
    selectedWatchman.value = watchman;
    selectedFilter.value = 'all';
    _applyFilter();
  }

  void setFilter(String filter) {
    selectedWatchman.value = null;
    selectedFilter.value = filter;
    _applyFilter();
  }

  void setStatusFilter(String status) {
    selectedStatus.value = status;
    _applyFilter();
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

  List<ScanLogModel> get _allDisplayedLogs {
    final ids = filteredRoundGroups.map((r) => r.roundId).toSet();
    return logs.where((l) => ids.contains(l.roundId)).toList();
  }

  int get totalRounds => filteredRoundGroups.length;
  int get completedRounds =>
      filteredRoundGroups.where((r) => r.isComplete).length;
  int get totalScans => _allDisplayedLogs.length;
  int get onTimeScans => _allDisplayedLogs
      .where((l) => l.status.trim().toLowerCase() == 'ontime')
      .length;
  int get lateScans => _allDisplayedLogs
      .where((l) => l.status.trim().toLowerCase() == 'late')
      .length;
  double get complianceRate =>
      totalScans == 0 ? 0.0 : (onTimeScans / totalScans) * 100;
  int get deletedWatchmanRounds =>
      roundGroups.where((g) => g.isWatchmanDeleted).length;
}
