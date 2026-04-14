import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/app_snackbar.dart';
import 'watchman_dashboard_controller.dart';

enum ScanState { idle, scanning, processing, success, error, locked }

class ScanController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final Rx<ScanState> scanState = ScanState.idle.obs;
  final RxList<QRCodeModel> buildingQRCodes = <QRCodeModel>[].obs;
  final RxList<ScanLogModel> currentRoundScans = <ScanLogModel>[].obs;
  final RxString statusMessage = ''.obs;
  final RxString roundId = ''.obs;
  final RxBool torchOn = false.obs;
  final RxInt nextExpectedIndex = 0.obs;
  final Rx<ScanLogModel?> lastScanLog = Rx<ScanLogModel?>(null);
  final RxBool isWithinSchedule = false.obs;
  final Rx<ScheduleSlot?> activeSlot = Rx<ScheduleSlot?>(null);
  final RxBool roundCompleted = false.obs;
  final RxString lockedReason = ''.obs;
  final RxList<ScheduleModel> todaySchedules = <ScheduleModel>[].obs;
  final RxBool isDataLoading = false.obs;

  // ✅ Active schedule
  ScheduleModel? _activeSchedule;

  // ✅ Last scan time for duration calculation
  DateTime? _lastScanTime;

  // ✅ Schedule to scan (set from dashboard when user taps a schedule)
  ScheduleModel? forcedSchedule;

  MobileScannerController? cameraController;

  UserModel? get currentUser => _authService.currentUser.value;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  String get watchmanId => currentUser?.uid ?? '';

  // ✅ Returns QRs in schedule-defined order
  List<QRCodeModel> get requiredQRCodes {
    final schedule = _activeSchedule ?? forcedSchedule;
    if (schedule == null) return List.from(buildingQRCodes);
    if (!schedule.hasSpecificQRCodes) return List.from(buildingQRCodes);

    final result = <QRCodeModel>[];
    for (final qrId in schedule.requiredQRIds) {
      final qr = buildingQRCodes.firstWhereOrNull((q) => q.id == qrId);
      if (qr != null) result.add(qr);
    }
    return result;
  }

  int get totalRequiredScans => requiredQRCodes.length;

  @override
  void onInit() {
    super.onInit();
    cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
    // Read forced schedule passed as route argument from the dashboard
    final args = Get.arguments;
    if (args is ScheduleModel) {
      forcedSchedule = args;
    }
    _loadData();
  }

  @override
  void onClose() {
    cameraController?.dispose();
    super.onClose();
  }

  Future<void> _loadData() async {
    isDataLoading.value = true;
    try {
      final codes = await _firebaseService.getQRCodes(buildingId);
      buildingQRCodes.assignAll(codes);

      final schedules = await _firebaseService.getSchedulesForWatchman(
          buildingId, watchmanId);
      final today = _todayShort();
      todaySchedules.assignAll(
          schedules.where((s) => s.weekdays.contains(today)).toList());

      await _loadTodayScansFromFirestore();
      _checkScheduleAndLock();
    } catch (e) {
      debugPrint('❌ ScanController _loadData error: $e');
    } finally {
      isDataLoading.value = false;
    }
  }

  Future<void> _loadTodayScansFromFirestore() async {
    final todayScans =
        await _firebaseService.getTodayScans(buildingId, watchmanId);

    roundCompleted.value = false;
    lockedReason.value = '';
    roundId.value = '';
    currentRoundScans.clear();
    nextExpectedIndex.value = 0;
    _lastScanTime = null;

    if (todayScans.isEmpty) return;

    final Map<String, List<ScanLogModel>> roundMap = {};
    for (final scan in todayScans) {
      roundMap.putIfAbsent(scan.roundId, () => []).add(scan);
    }

    // Use forced schedule if set (from dashboard tap)
    final targetSchedule = forcedSchedule;

    for (final schedule
        in targetSchedule != null ? [targetSchedule] : todaySchedules) {
      for (final slot in schedule.slots) {
        final slotStart = _parseTime(slot.startTime);
        final slotEnd = _parseTime(slot.endTime);
        final totalGates = schedule.hasSpecificQRCodes
            ? schedule.requiredQRIds.length
            : buildingQRCodes.length;

        for (final entry in roundMap.entries) {
          final roundScans = entry.value;
          roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
          if (roundScans.isEmpty) continue;

          final firstScan = roundScans
              .reduce((a, b) => a.scannedAt.isBefore(b.scannedAt) ? a : b);
          final belongsToSlot = firstScan.scannedAt.isAfter(slotStart) &&
              firstScan.scannedAt.isBefore(slotEnd);

          if (belongsToSlot) {
            if (roundScans.length >= totalGates) {
              if (slot.isWithinScanWindow()) {
                roundCompleted.value = true;
                roundId.value = entry.key;
                currentRoundScans.assignAll(roundScans);
                nextExpectedIndex.value = totalGates;
                lockedReason.value =
                    'All $totalGates gates scanned!\nRound complete.';
                return;
              }
            } else {
              if (slot.isWithinScanWindow()) {
                roundId.value = entry.key;
                currentRoundScans.assignAll(roundScans);
                nextExpectedIndex.value = roundScans.length;
                _activeSchedule = schedule;
                _lastScanTime = roundScans.last.scannedAt;
                return;
              }
            }
          }
        }
      }
    }
  }

  void _checkScheduleAndLock() {
    activeSlot.value = null;
    isWithinSchedule.value = false;
    _activeSchedule = null;

    if (roundCompleted.value) {
      scanState.value = ScanState.locked;
      statusMessage.value = lockedReason.value;
      return;
    }

    final schedulesToCheck =
        forcedSchedule != null ? [forcedSchedule!] : todaySchedules;

    for (final schedule in schedulesToCheck) {
      for (final slot in schedule.slots) {
        if (slot.isWithinScanWindow()) {
          activeSlot.value = slot;
          isWithinSchedule.value = true;
          _activeSchedule = schedule;
          return;
        }
      }
    }
    statusMessage.value = 'No active schedule at this time';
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

  Future<void> onScanDetected(BarcodeCapture capture) async {
    if (scanState.value == ScanState.processing ||
        scanState.value == ScanState.locked) {
      return;
    }
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;
    await processScan(barcode!.rawValue!);
  }

  Future<void> processScan(String scannedData) async {
    scanState.value = ScanState.processing;
    try {
      if (roundCompleted.value) {
        _setLocked(lockedReason.value);
        return;
      }
      if (!scannedData.startsWith('GT:')) {
        _setError('Invalid QR Code — Not a GuardTrack code');
        return;
      }
      final parts = scannedData.split(':');
      if (parts.length < 5) {
        _setError('Invalid QR format');
        return;
      }

      final scannedBuildingId = parts[1];
      // parts[2] = locationId, parts[3] = positionIndex, parts[4] = qrId
      final scannedQrId = parts.length >= 6 ? parts[4] : parts[3];

      if (scannedBuildingId != buildingId) {
        _setError('QR code belongs to a different building');
        return;
      }

      _checkScheduleAndLock();
      if (!isWithinSchedule.value) {
        _setError('Not within scheduled patrol time');
        return;
      }

      final required = requiredQRCodes;
      final totalGates = required.length;

      if (totalGates == 0) {
        _setError('No gates configured for this schedule');
        return;
      }

      final expectedIndex = nextExpectedIndex.value % totalGates;
      final expectedQR = required[expectedIndex];

      if (scannedQrId != expectedQR.id) {
        final inRequired = required.any((q) => q.id == scannedQrId);
        final exists = buildingQRCodes.any((q) => q.id == scannedQrId);
        if (!exists) {
          _setError('QR code not recognized');
          return;
        }
        if (!inRequired) {
          _setError(
              'This gate is not in this schedule.\nScan: ${expectedQR.position}');
          return;
        }
        _setError(
            'Wrong order! Scan ${expectedQR.position} next\n(#${expectedIndex + 1} of $totalGates)');
        return;
      }

      final alreadyScanned =
          currentRoundScans.any((s) => s.qrCodeId == scannedQrId);
      if (alreadyScanned) {
        await _verifyAndResyncRound(totalGates);
        if (currentRoundScans.any((s) => s.qrCodeId == scannedQrId)) {
          _setError('${expectedQR.position} already scanned!\nScan next gate.');
          return;
        }
      }

      if (nextExpectedIndex.value % totalGates == 0 || roundId.value.isEmpty) {
        roundId.value = const Uuid().v4();
        currentRoundScans.clear();
        _lastScanTime = null;
      }

      final now = DateTime.now();
      final status = _determineScanStatus();

      // ✅ Calculate duration since last scan
      int? durationSeconds;
      if (_lastScanTime != null) {
        durationSeconds = now.difference(_lastScanTime!).inSeconds;
      }
      _lastScanTime = now;

      const uuid = Uuid();
      final log = ScanLogModel(
        id: uuid.v4(),
        watchmanId: watchmanId,
        watchmanName: currentUser?.name ?? 'Unknown',
        buildingId: buildingId,
        qrCodeId: expectedQR.id,
        position: expectedQR.position,
        locationId: expectedQR.locationId,
        locationName: expectedQR.locationName,
        positionIndex: expectedIndex,
        scheduleId: _activeSchedule?.id ?? '',
        scannedAt: now,
        status: status,
        roundId: roundId.value,
        scanDurationSeconds: durationSeconds,
      );

      await _firebaseService.saveScanLog(log);
      currentRoundScans.add(log);
      lastScanLog.value = log;
      nextExpectedIndex.value++;

      // ✅ Create late alert for owner
      if (status == 'late') {
        _createAlert(AppConstants.alertLateScan,
            '⚠️ ${currentUser?.name} scanned ${expectedQR.position} LATE at ${_formatTime(now)}');
      }

      if (currentRoundScans.length == totalGates) {
        roundCompleted.value = true;
        lockedReason.value =
            'All $totalGates gates scanned! 🎉\nRound complete.';
        scanState.value = ScanState.locked;
        statusMessage.value = '🎉 All $totalGates gates done! Round Complete!';
        AppSnackbar.success(
            '🎉 Round Complete!', 'All $totalGates gates scanned!');
        _refreshDashboard();
      } else {
        final nextIdx = nextExpectedIndex.value % totalGates;
        final nextGate = required[nextIdx];
        scanState.value = ScanState.success;
        statusMessage.value =
            '✅ ${expectedQR.position} scanned!\nNext: ${nextGate.position} (#${nextExpectedIndex.value + 1} of $totalGates)';
        AppSnackbar.success('✅ Scanned!',
            '${currentRoundScans.length}/$totalGates · Next: ${nextGate.position}');
        await Future.delayed(const Duration(seconds: 1));
        if (scanState.value == ScanState.success) {
          scanState.value = ScanState.scanning;
          statusMessage.value = _buildStatusMessage();
        }
      }
    } catch (e) {
      debugPrint('❌ processScan error: $e');
      _setError('Failed to save scan. Check connection.');
    }
  }

  Future<void> _verifyAndResyncRound(int totalGates) async {
    try {
      final todayScans =
          await _firebaseService.getTodayScans(buildingId, watchmanId);
      if (roundId.value.isNotEmpty) {
        final roundScans =
            todayScans.where((s) => s.roundId == roundId.value).toList();
        roundScans.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
        if (roundScans.isNotEmpty) {
          currentRoundScans.assignAll(roundScans);
          nextExpectedIndex.value = roundScans.length;
          if (roundScans.isNotEmpty) _lastScanTime = roundScans.last.scannedAt;
        }
      }
    } catch (e) {
      debugPrint('❌ Resync error: $e');
    }
  }

  String _determineScanStatus() {
    if (activeSlot.value == null) return 'late';
    final now = DateTime.now();
    final slotStart = _parseTime(activeSlot.value!.startTime);
    final slotEnd = _parseTime(activeSlot.value!.endTime);
    final graceStart = slotStart
        .subtract(Duration(minutes: activeSlot.value!.gracePeriodMinutes));
    return now.isAfter(graceStart) && now.isBefore(slotEnd) ? 'ontime' : 'late';
  }

  void _createAlert(String type, String message) {
    try {
      const uuid = Uuid();
      final alert = AlertModel(
        id: uuid.v4(),
        buildingId: buildingId,
        watchmanId: watchmanId,
        watchmanName: currentUser?.name ?? '',
        type: type,
        message: message,
        createdAt: DateTime.now(),
        scheduleId: _activeSchedule?.id,
        locationName: _activeSchedule?.locationName,
      );
      _firebaseService.createAlert(alert);
    } catch (e) {
      debugPrint('❌ Create alert error: $e');
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _setError(String message) {
    scanState.value = ScanState.error;
    statusMessage.value = message;
    AppSnackbar.error('Scan Failed', message);
    Future.delayed(const Duration(seconds: 2), () {
      if (scanState.value == ScanState.error) {
        scanState.value = ScanState.scanning;
        statusMessage.value = _buildStatusMessage();
      }
    });
  }

  void _setLocked(String message) {
    scanState.value = ScanState.locked;
    statusMessage.value = message;
    AppSnackbar.warning('Slot Locked', message);
  }

  String _buildStatusMessage() {
    if (roundCompleted.value) return lockedReason.value;
    if (!isWithinSchedule.value) return 'No active schedule at this time';
    final required = requiredQRCodes;
    if (required.isEmpty) return 'No gates configured';
    final idx = nextExpectedIndex.value % required.length;
    return 'Scan: ${required[idx].position} (#${idx + 1} of ${required.length})';
  }

  void _refreshDashboard() {
    if (Get.isRegistered<WatchmanDashboardController>()) {
      Get.find<WatchmanDashboardController>().loadDashboard();
    }
  }

  void toggleTorch() {
    torchOn.value = !torchOn.value;
    cameraController?.toggleTorch();
  }

  void startScanning() {
    _loadData().then((_) {
      if (!roundCompleted.value && isWithinSchedule.value) {
        scanState.value = ScanState.scanning;
        statusMessage.value = _buildStatusMessage();
      } else {
        statusMessage.value = _buildStatusMessage();
      }
    });
  }

  // ✅ Check for missed scans and create alerts
  Future<void> checkAndAlertMissedScans() async {
    try {
      for (final schedule in todaySchedules) {
        for (final slot in schedule.slots) {
          if (slot.isPast()) {
            // Slot has passed — check if all scans were done
            final slotStart = _parseTime(slot.startTime);
            final slotEnd = _parseTime(slot.endTime);
            final todayScans =
                await _firebaseService.getTodayScans(buildingId, watchmanId);
            final slotScans = todayScans
                .where((s) =>
                    s.scannedAt.isAfter(slotStart) &&
                    s.scannedAt.isBefore(slotEnd))
                .toList();

            final required = schedule.requiredQRIds.length;
            if (slotScans.isEmpty && required > 0) {
              _createAlert(AppConstants.alertMissedScan,
                  '🚨 ${currentUser?.name} MISSED patrol at ${slot.startTime}-${slot.endTime} (${schedule.locationName ?? ''})');
            } else if (slotScans.length < required) {
              _createAlert(AppConstants.alertIncompleteRound,
                  '⚠️ ${currentUser?.name} incomplete patrol: ${slotScans.length}/$required gates at ${slot.startTime}');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('❌ checkAndAlertMissedScans error: $e');
    }
  }
}

// Keep AppConstants reference accessible
class AppConstants {
  static const String alertMissedScan = 'missed_scan';
  static const String alertLateScan = 'late_scan';
  static const String alertIncompleteRound = 'incomplete_round';
}
