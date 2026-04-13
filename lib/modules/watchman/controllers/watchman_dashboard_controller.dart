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
    final roundIds = todayScans.map((s) => s.roundId).toSet();

    for (final schedule in todaySchedules) {
      final required =
          schedule.requiredScanCount > 0 ? schedule.requiredScanCount : 1;

      for (final slot in schedule.slots) {
        final slotStart = _parseTime(slot.startTime);
        final slotEnd = _parseTime(slot.endTime);

        for (final rid in roundIds) {
          final roundScans = todayScans.where((s) => s.roundId == rid).toList();
          if (roundScans.length >= required) {
            final first = roundScans
                .reduce((a, b) => a.scannedAt.isBefore(b.scannedAt) ? a : b);
            if (first.scannedAt.isAfter(slotStart) &&
                first.scannedAt.isBefore(slotEnd)) {
              final key = '${slot.startTime}-${slot.endTime}-${schedule.id}';
              if (!completedSlotKeys.contains(key)) completedSlotKeys.add(key);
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

  // ✅ Get scans that belong to a specific slot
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
