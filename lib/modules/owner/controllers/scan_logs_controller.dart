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

  ScanRoundGroup({
    required this.roundId,
    required this.watchmanId,
    required this.watchmanName,
    required this.locationName,
    required this.isWatchmanDeleted,
    required this.scans,
    required this.startedAt,
    required this.totalRequired,
  });

  bool get isComplete => scans.length >= totalRequired;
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

  // ✅ Total scan round duration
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
  final RxString selectedFilter = 'active'.obs;

  // ✅ Date filter
  final Rx<DateTime?> fromDate = Rx<DateTime?>(null);
  final Rx<DateTime?> toDate = Rx<DateTime?>(null);
  final RxBool isDateFiltered = false.obs;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  @override
  void onInit() {
    super.onInit();
    _loadAll();
  }

  Future<void> _loadAll() async {
    isLoading.value = true;
    try {
      await _loadActiveWatchmen();
      _listenLogs();
    } catch (e) {
      isLoading.value = false;
    }
  }

  Future<void> _loadActiveWatchmen() async {
    try {
      final list = await _firebaseService.getWatchmen(buildingId);
      activeWatchmen.assignAll(list);
    } catch (e) {
      debugPrint('❌ Load watchmen error: $e');
    }
  }

  void _listenLogs() {
    _firebaseService.getScanLogsStream(buildingId, limit: 1000).listen((list) {
      logs.assignAll(list);
      _groupByRound(list);
      isLoading.value = false;
    }, onError: (e) {
      isLoading.value = false;
    });
  }

  // ✅ Load logs by date range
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
      grouped.putIfAbsent(log.roundId, () => []).add(log);
    }

    final List<ScanRoundGroup> groups = [];
    for (final entry in grouped.entries) {
      final roundScans = entry.value;
      roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));

      final watchmanId = roundScans.first.watchmanId;
      final watchmanName = roundScans.first.watchmanName;
      final locationName = roundScans.first.locationName;
      final isDeleted = !activeWatchmen.any((w) => w.uid == watchmanId);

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
        totalRequired: roundScans.length, // dynamic
      ));
    }

    groups.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    roundGroups.assignAll(groups);
    _applyFilter();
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
    filteredRoundGroups.assignAll(filtered);
  }

  void filterByWatchman(UserModel? watchman) {
    selectedWatchman.value = watchman;
    selectedFilter.value = 'active';
    _applyFilter();
  }

  void setFilter(String filter) {
    selectedWatchman.value = null;
    selectedFilter.value = filter;
    _applyFilter();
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
