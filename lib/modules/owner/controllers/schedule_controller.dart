import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/app_snackbar.dart';

class ScheduleController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final RxList<ScheduleModel> schedules = <ScheduleModel>[].obs;
  final RxList<UserModel> watchmen = <UserModel>[].obs;
  final RxList<LocationModel> locations = <LocationModel>[].obs;
  final RxList<QRCodeModel> locationQRCodes = <QRCodeModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isWatchmenLoading = false.obs;
  final RxBool isDataReady = false.obs;
  final RxBool isSaving = false.obs;

  final titleController = TextEditingController();
  final RxList<ScheduleSlot> slots = <ScheduleSlot>[].obs;
  final RxList<String> selectedDays = <String>[].obs;
  final Rx<UserModel?> selectedWatchman = Rx<UserModel?>(null);
  final Rx<LocationModel?> selectedLocation = Rx<LocationModel?>(null);
  final RxList<String> selectedQRIds = <String>[].obs;
  final RxBool selectAllQR = false.obs;
  final formKey = GlobalKey<FormState>();

  final RxBool isEditing = false.obs;
  ScheduleModel? editingSchedule;

  BuildContext? _sheetContext;

  final List<String> allDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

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

  @override
  void onClose() {
    titleController.dispose();
    super.onClose();
  }

  Future<void> _loadAll() async {
    isLoading.value = true;
    isDataReady.value = false;
    try {
      await Future.wait([_loadWatchmen(), _loadLocations()]);
      _listenSchedules();
      _listenLocations();
    } catch (e) {
      debugPrint('❌ _loadAll error: $e');
      isLoading.value = false;
    }
  }

  Future<void> _loadWatchmen() async {
    isWatchmenLoading.value = true;
    try {
      final list = await _firebaseService.getWatchmen(buildingId);
      watchmen.assignAll(list);
    } catch (e) {
      debugPrint('❌ Load watchmen error: $e');
    } finally {
      isWatchmenLoading.value = false;
    }
  }

  Future<void> _loadLocations() async {
    try {
      final list = await _firebaseService.getLocations(buildingId);
      locations.assignAll(list);
      debugPrint('✅ Locations loaded: ${list.length}');
    } catch (e) {
      debugPrint('❌ Load locations error: $e');
    }
  }

  void _listenLocations() {
    _firebaseService.getLocationsStream(buildingId).listen((list) {
      locations.assignAll(list);
    });
  }

  void _listenSchedules() {
    _firebaseService.getSchedulesStream(buildingId).listen(
      (list) {
        schedules.assignAll(list);
        isLoading.value = false;
        isDataReady.value = true;
      },
      onError: (e) {
        isLoading.value = false;
        isDataReady.value = true;
      },
    );
  }

  void setSheetContext(BuildContext ctx) => _sheetContext = ctx;

  Future<void> onLocationSelected(LocationModel? location) async {
    selectedLocation.value = location;
    selectedQRIds.clear();
    selectAllQR.value = false;
    locationQRCodes.clear();
    if (location == null) return;
    try {
      final qrs =
          await _firebaseService.getQRCodesByLocation(buildingId, location.id);
      locationQRCodes.assignAll(qrs);
      debugPrint('✅ Location QRs loaded: ${qrs.length}');
    } catch (e) {
      debugPrint('❌ Load location QRs error: $e');
    }
  }

  void toggleQRSelection(String qrId) {
    if (selectedQRIds.contains(qrId)) {
      selectedQRIds.remove(qrId);
    } else {
      selectedQRIds.add(qrId);
    }
    selectAllQR.value = selectedQRIds.length == locationQRCodes.length;
  }

  void toggleSelectAllQR() {
    if (selectAllQR.value) {
      selectedQRIds.clear();
      selectAllQR.value = false;
    } else {
      selectedQRIds.assignAll(locationQRCodes.map((q) => q.id).toList());
      selectAllQR.value = true;
    }
  }

  List<QRCodeModel> get selectedQRCodes =>
      locationQRCodes.where((q) => selectedQRIds.contains(q.id)).toList()
        ..sort((a, b) => a.positionIndex.compareTo(b.positionIndex));

  void toggleDay(String day) {
    if (selectedDays.contains(day)) {
      selectedDays.remove(day);
    } else {
      selectedDays.add(day);
    }
  }

  Future<void> addTimeSlot(BuildContext context) async {
    TimeOfDay? start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (start == null) return;
    if (!context.mounted) return;
    TimeOfDay? end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start.hour + 1, minute: start.minute),
    );
    if (end == null) return;
    final s =
        '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';
    final e =
        '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';

    // ✅ Validate end > start
    final startMins = start.hour * 60 + start.minute;
    final endMins = end.hour * 60 + end.minute;
    if (endMins <= startMins) {
      AppSnackbar.warning('Invalid Time', 'End time must be after start time');
      return;
    }

    final newSlot =
        ScheduleSlot(startTime: s, endTime: e, gracePeriodMinutes: 10);

    // ✅ Duplicate slot check within same form
    if (_isDuplicateInForm(newSlot)) {
      AppSnackbar.warning('Duplicate Slot', '$s – $e is already added');
      return;
    }

    // ✅ Overlap check within same form
    for (final existing in slots) {
      if (_timeSlotsOverlap(newSlot, existing)) {
        AppSnackbar.warning('Overlapping Slot',
            '$s–$e overlaps with ${existing.startTime}–${existing.endTime}');
        return;
      }
    }

    slots.add(newSlot);
  }

  void removeSlot(int index) => slots.removeAt(index);

  // ✅ Check if new slot duplicates an existing slot in the current form
  bool _isDuplicateInForm(ScheduleSlot newSlot) {
    return slots.any((s) =>
        s.startTime == newSlot.startTime && s.endTime == newSlot.endTime);
  }

  Future<void> openEditSchedule(
      ScheduleModel schedule, BuildContext context) async {
    isEditing.value = true;
    editingSchedule = schedule;
    titleController.text = schedule.title;
    selectedDays.assignAll(schedule.weekdays);
    slots.assignAll(schedule.slots);
    selectedQRIds.assignAll(schedule.requiredQRIds);

    if (schedule.locationId != null) {
      final loc =
          locations.firstWhereOrNull((l) => l.id == schedule.locationId);
      selectedLocation.value = loc;
      if (loc != null) {
        final qrs =
            await _firebaseService.getQRCodesByLocation(buildingId, loc.id);
        locationQRCodes.assignAll(qrs);
        selectAllQR.value = selectedQRIds.length == locationQRCodes.length;
      }
    }

    selectedWatchman.value = schedule.watchmanId != null
        ? watchmen.firstWhereOrNull((w) => w.uid == schedule.watchmanId)
        : null;
  }

  // ✅ Check if a slot conflicts with existing schedules for the same watchman
  // Conflict = same watchman + overlapping day + overlapping time slot
  String? _checkDuplicateSlot() {
    final watchmanId = selectedWatchman.value?.uid;

    for (final existing in schedules) {
      // Skip the schedule being edited
      if (isEditing.value &&
          editingSchedule != null &&
          existing.id == editingSchedule!.id) {
        continue;
      }

      // Only check schedules assigned to the same watchman
      // (null watchmanId = "All Watchmen" — always check those too)
      final sameWatchman = existing.watchmanId == watchmanId;
      final bothAllWatchmen = existing.watchmanId == null && watchmanId == null;
      if (!sameWatchman && !bothAllWatchmen) continue;

      // Check if any day overlaps
      final dayOverlap = selectedDays.any((d) => existing.weekdays.contains(d));
      if (!dayOverlap) continue;

      // Check if any time slot overlaps
      for (final newSlot in slots) {
        for (final existSlot in existing.slots) {
          if (_timeSlotsOverlap(newSlot, existSlot)) {
            final days = selectedDays
                .where((d) => existing.weekdays.contains(d))
                .join(', ');
            return 'Time conflict with "${existing.title}"'
                '${existSlot.startTime}–${existSlot.endTime} on $days';
          }
        }
      }
    }
    return null; // no conflict
  }

  // Returns true if slot A and slot B overlap in time
  bool _timeSlotsOverlap(ScheduleSlot a, ScheduleSlot b) {
    int toMinutes(String t) {
      final p = t.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    final aStart = toMinutes(a.startTime);
    final aEnd = toMinutes(a.endTime);
    final bStart = toMinutes(b.startTime);
    final bEnd = toMinutes(b.endTime);

    // Overlap if one starts before the other ends
    return aStart < bEnd && bStart < aEnd;
  }

  Future<void> saveSchedule() async {
    if (!formKey.currentState!.validate()) return;
    if (slots.isEmpty) {
      AppSnackbar.warning('No Time Slots', 'Add at least one time slot');
      return;
    }
    if (selectedDays.isEmpty) {
      AppSnackbar.warning('No Days', 'Select at least one day');
      return;
    }
    if (selectedLocation.value == null) {
      AppSnackbar.warning('No Location', 'Select a location');
      return;
    }
    if (selectedQRIds.isEmpty) {
      AppSnackbar.warning('No Gates', 'Select at least one gate');
      return;
    }

    // ✅ Duplicate time slot check
    final conflict = _checkDuplicateSlot();
    if (conflict != null) {
      AppSnackbar.error('Time Conflict', conflict);
      return;
    }

    isSaving.value = true;
    try {
      if (isEditing.value && editingSchedule != null) {
        await _firebaseService.updateSchedule(editingSchedule!.id, {
          'title': titleController.text.trim(),
          'watchmanId': selectedWatchman.value?.uid,
          'slots': slots.map((s) => s.toMap()).toList(),
          'weekdays': List.from(selectedDays),
          'locationId': selectedLocation.value!.id,
          'locationName': selectedLocation.value!.name,
          'requiredQRIds': List.from(selectedQRIds),
          'requiredScanCount': selectedQRIds.length,
        });
        AppSnackbar.success(
            'Updated', 'Schedule updated with ${selectedQRIds.length} gates');
      } else {
        const uuid = Uuid();
        final schedule = ScheduleModel(
          id: uuid.v4(),
          buildingId: buildingId,
          watchmanId: selectedWatchman.value?.uid,
          title: titleController.text.trim(),
          slots: List.from(slots),
          weekdays: List.from(selectedDays),
          isActive: true,
          createdAt: DateTime.now(),
          locationId: selectedLocation.value!.id,
          locationName: selectedLocation.value!.name,
          requiredQRIds: List.from(selectedQRIds),
          requiredScanCount: selectedQRIds.length,
        );
        await _firebaseService.saveSchedule(schedule);
        AppSnackbar.success(
            'Created', 'Schedule saved with ${selectedQRIds.length} gates');
      }

      _clearForm();

      if (_sheetContext != null && Navigator.of(_sheetContext!).canPop()) {
        Navigator.of(_sheetContext!).pop();
        _sheetContext = null;
      } else {
        Get.back();
      }
    } catch (e) {
      debugPrint('❌ saveSchedule error: $e');
      AppSnackbar.error('Error', 'Failed to save schedule');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteSchedule(String id) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Delete Schedule?'),
      content: const Text('This schedule will be removed permanently.'),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () => Get.back(result: true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Delete', style: TextStyle(color: Colors.white)),
        ),
      ],
    ));
    if (confirmed != true) return;
    try {
      await _firebaseService.deleteSchedule(id);
      AppSnackbar.success('Deleted', 'Schedule removed');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to delete');
    }
  }

  Future<void> refreshWatchmen() async => _loadWatchmen();

  String getWatchmanName(String? watchmanId) {
    if (watchmanId == null || watchmanId.isEmpty) return 'All Watchmen';
    return watchmen
            .firstWhereOrNull((w) => w.uid.trim() == watchmanId.trim())
            ?.name ??
        'Loading...';
  }

  void _clearForm() {
    titleController.clear();
    slots.clear();
    selectedDays.clear();
    selectedWatchman.value = null;
    selectedLocation.value = null;
    selectedQRIds.clear();
    selectAllQR.value = false;
    locationQRCodes.clear();
    isEditing.value = false;
    editingSchedule = null;
  }

  String? validateName(String? v) =>
      v == null || v.trim().isEmpty ? 'Required' : null;
  String? validateEmail(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    if (!GetUtils.isEmail(v)) return 'Invalid email';
    return null;
  }

  String? validatePhone(String? v) =>
      v == null || v.trim().isEmpty ? 'Required' : null;
  String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    if (v.length < 6) return 'Min 6 characters';
    return null;
  }

  String? validateEditPassword(String? v) {
    if (v == null || v.isEmpty) return null;
    if (v.length < 6) return 'Min 6 characters';
    return null;
  }
}
