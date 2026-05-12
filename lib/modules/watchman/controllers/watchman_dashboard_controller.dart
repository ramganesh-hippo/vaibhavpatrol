import 'package:get/get.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';
import '../../../routes/app_routes.dart';

class WatchmanDashboardController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final RxList<ScheduleModel> todaySchedules = <ScheduleModel>[].obs;
  final RxList<ScanLogModel> todayScans = <ScanLogModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt completedRoundsToday = 0.obs;
  final RxList<String> completedSlotKeys = <String>[].obs;

  UserModel? get currentUser => _authService.currentUser.value;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  String get watchmanId => currentUser?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    isLoading.value = true;
    try {
      await Future.wait([_loadSchedules(), _loadTodayScans()]);
      _markCompletedSlots();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadSchedules() async {
    final schedules =
        await _firebaseService.getSchedulesForWatchman(buildingId, watchmanId);
    final today = _todayShort();
    todaySchedules
        .assignAll(schedules.where((s) => s.weekdays.contains(today)).toList());
  }

  Future<void> _loadTodayScans() async {
    final scans = await _firebaseService.getTodayScans(buildingId, watchmanId);
    todayScans.assignAll(scans);

    final roundIds = scans.map((s) => s.roundId).toSet();
    int completed = 0;
    for (final rid in roundIds) {
      final roundScans = scans.where((s) => s.roundId == rid).toList();
      if (roundScans.isNotEmpty) completed++;
    }
    completedRoundsToday.value = completed;
  }

  void _markCompletedSlots() {
    completedSlotKeys.clear();

    // Sort rounds by first-scan time so earliest round gets matched to earliest slot.
    final allRoundIds = todayScans.map((s) => s.roundId).toSet().toList();
    allRoundIds.sort((a, b) {
      DateTime first(String rid) => todayScans
          .where((s) => s.roundId == rid)
          .map((s) => s.scannedAt)
          .reduce((x, y) => x.isBefore(y) ? x : y);
      return first(a).compareTo(first(b));
    });

    // Each round must mark at most ONE slot — track which are already used.
    final usedRoundIds = <String>{};

    for (final schedule in todaySchedules) {
      final required =
          schedule.requiredScanCount > 0 ? schedule.requiredScanCount : 1;

      // Process slots in time order so earlier slots get priority.
      final sortedSlots = [...schedule.slots]
        ..sort((a, b) =>
            _parseTime(a.startTime).compareTo(_parseTime(b.startTime)));

      for (final slot in sortedSlots) {
        final slotStart = _parseTime(slot.startTime);
        final slotEnd = _parseTime(slot.endTime);
        final graceStart =
            slotStart.subtract(Duration(minutes: slot.gracePeriodMinutes));
        final key = '${slot.startTime}-${slot.endTime}-${schedule.id}';

        for (final rid in allRoundIds) {
          if (usedRoundIds.contains(rid)) continue;

          final roundScans =
              todayScans.where((s) => s.roundId == rid).toList();
          if (roundScans.isEmpty) continue;

          // Only allow a round to mark slots of the schedule it was scanned for.
          // Rounds with an empty scheduleId (legacy) can match any schedule.
          final roundScheduleId = roundScans.first.scheduleId;
          if (roundScheduleId.isNotEmpty &&
              roundScheduleId != schedule.id) {
            continue;
          }

          if (roundScans.length >= required) {
            final first = roundScans
                .reduce((a, b) => a.scannedAt.isBefore(b.scannedAt) ? a : b);
            if (first.scannedAt.isAfter(graceStart) &&
                first.scannedAt.isBefore(slotEnd)) {
              if (!completedSlotKeys.contains(key)) completedSlotKeys.add(key);
              usedRoundIds.add(rid); // this round is consumed — can't mark another slot
              break;
            }
          }
        }
      }
    }
  }

  bool isSlotCompleted(ScheduleSlot slot) {
    return completedSlotKeys
        .any((k) => k.startsWith('${slot.startTime}-${slot.endTime}'));
  }

  // Get scans that belong to a specific slot
  List<ScanLogModel> getScansForSlot(ScheduleSlot slot, String scheduleId) {
    final slotStart = _parseTime(slot.startTime);
    final slotEnd = _parseTime(slot.endTime);

    // Find round for this slot
    final roundIds = todayScans.map((s) => s.roundId).toSet();
    for (final rid in roundIds) {
      final roundScans = todayScans
          .where((s) => s.roundId == rid && s.scheduleId == scheduleId)
          .toList();
      if (roundScans.isEmpty) continue;
      final first = roundScans
          .reduce((a, b) => a.scannedAt.isBefore(b.scannedAt) ? a : b);
      if (first.scannedAt.isAfter(slotStart) &&
          first.scannedAt.isBefore(slotEnd)) {
        roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
        return roundScans;
      }
    }
    return [];
  }

  DateTime _parseTime(String timeStr) {
    final now = DateTime.now();
    final parts = timeStr.split(':');
    return DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
  }

  String _todayShort() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[DateTime.now().weekday - 1];
  }

  int get totalScansToday => todayScans.length;
  int get onTimeScans =>
      todayScans.where((s) => s.status.trim().toLowerCase() == 'ontime').length;

  @override
  Future<void> refresh() => loadDashboard();

  Future<void> signOut() async {
    await _authService.signOut();
    Get.offAllNamed(AppRoutes.login);
  }
}
