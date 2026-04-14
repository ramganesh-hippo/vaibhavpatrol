import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';
import '../models/app_models.dart';
import '../../core/constants/app_constants.dart';

class FirebaseService extends GetxService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // ── Users ──────────────────────────────────────────────────────────────────
  Future<void> createUser(UserModel user) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc =
        await _db.collection(AppConstants.usersCollection).doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.usersCollection).doc(uid).update(data);
  }

  Stream<List<UserModel>> getWatchmenStream(String buildingId) {
    return _db
        .collection(AppConstants.usersCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('role', isEqualTo: AppConstants.roleWatchman)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList());
  }

  Future<List<UserModel>> getWatchmen(String buildingId) async {
    final snap = await _db
        .collection(AppConstants.usersCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('role', isEqualTo: AppConstants.roleWatchman)
        .get();
    return snap.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList();
  }

  Stream<List<UserModel>> getOwnersStream(String buildingId) {
    return _db
        .collection(AppConstants.usersCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('role', isEqualTo: AppConstants.roleOwner)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList());
  }


  // ── Locations ──────────────────────────────────────────────────────────────
  Future<void> saveLocation(LocationModel loc) async {
    await _db
        .collection(AppConstants.locationsCollection)
        .doc(loc.id)
        .set(loc.toMap());
  }

  Future<void> updateLocation(String id, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.locationsCollection).doc(id).update(data);
  }

  Future<void> deleteLocation(String id) async {
    await _db
        .collection(AppConstants.locationsCollection)
        .doc(id)
        .update({'isActive': false});
  }

  Stream<List<LocationModel>> getLocationsStream(String buildingId) {
    return _db
        .collection(AppConstants.locationsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => LocationModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  Future<List<LocationModel>> getLocations(String buildingId) async {
    final snap = await _db
        .collection(AppConstants.locationsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .get();
    final list =
        snap.docs.map((d) => LocationModel.fromMap(d.data(), d.id)).toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  // ── QR Codes ───────────────────────────────────────────────────────────────
  Future<void> saveQRCode(QRCodeModel qr) async {
    await _db
        .collection(AppConstants.qrCodesCollection)
        .doc(qr.id)
        .set(qr.toMap());
  }

  Future<List<QRCodeModel>> getQRCodes(String buildingId) async {
    final snap = await _db
        .collection(AppConstants.qrCodesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .get();
    final list =
        snap.docs.map((d) => QRCodeModel.fromMap(d.data(), d.id)).toList();
    list.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
    return list;
  }

  Future<List<QRCodeModel>> getQRCodesByLocation(
      String buildingId, String locationId) async {
    final snap = await _db
        .collection(AppConstants.qrCodesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('locationId', isEqualTo: locationId)
        .where('isActive', isEqualTo: true)
        .get();
    final list =
        snap.docs.map((d) => QRCodeModel.fromMap(d.data(), d.id)).toList();
    list.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
    return list;
  }

  Stream<List<QRCodeModel>> getQRCodesStream(String buildingId) {
    return _db
        .collection(AppConstants.qrCodesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => QRCodeModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
      return list;
    });
  }

  Stream<List<QRCodeModel>> getQRCodesByLocationStream(
      String buildingId, String locationId) {
    return _db
        .collection(AppConstants.qrCodesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('locationId', isEqualTo: locationId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => QRCodeModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
      return list;
    });
  }

  Future<void> deleteQRCode(String id) async {
    await _db
        .collection(AppConstants.qrCodesCollection)
        .doc(id)
        .update({'isActive': false});
  }

  Future<void> updateQRCodeIndex(String id, int newIndex) async {
    await _db
        .collection(AppConstants.qrCodesCollection)
        .doc(id)
        .update({'positionIndex': newIndex});
  }

  Future<void> updateQRCodeName(
      String id, String name, String description) async {
    await _db.collection(AppConstants.qrCodesCollection).doc(id).update({
      'position': name,
      'description': description.isEmpty ? null : description,
    });
  }

  // ── Schedules ──────────────────────────────────────────────────────────────
  Future<void> saveSchedule(ScheduleModel schedule) async {
    await _db
        .collection(AppConstants.schedulesCollection)
        .doc(schedule.id)
        .set(schedule.toMap());
  }

  Future<void> updateSchedule(String id, Map<String, dynamic> data) async {
    await _db.collection(AppConstants.schedulesCollection).doc(id).update(data);
  }

  Stream<List<ScheduleModel>> getSchedulesStream(String buildingId) {
    return _db
        .collection(AppConstants.schedulesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ScheduleModel.fromMap(d.data(), d.id))
            .toList());
  }

  Future<List<ScheduleModel>> getSchedulesForWatchman(
      String buildingId, String watchmanId) async {
    final snap = await _db
        .collection(AppConstants.schedulesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .get();
    final all =
        snap.docs.map((d) => ScheduleModel.fromMap(d.data(), d.id)).toList();
    return all
        .where((s) => s.watchmanId == null || s.watchmanId == watchmanId)
        .toList();
  }

  /// Fetches all ACTIVE schedules for a building (used for missed round generation).
  Future<List<ScheduleModel>> getAllActiveSchedules(String buildingId) async {
    final snap = await _db
        .collection(AppConstants.schedulesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isActive', isEqualTo: true)
        .get();
    return snap.docs
        .map((d) => ScheduleModel.fromMap(d.data(), d.id))
        .toList();
  }

  /// Fetches ALL schedules (active + inactive) for history/log lookups.
  /// Uses requiredScanCount when set; falls back to requiredQRIds.length.
  Future<Map<String, int>> getAllScheduleRequiredCounts(
      String buildingId) async {
    final snap = await _db
        .collection(AppConstants.schedulesCollection)
        .where('buildingId', isEqualTo: buildingId)
        .get();
    final result = <String, int>{};
    for (final d in snap.docs) {
      final s = ScheduleModel.fromMap(d.data(), d.id);
      final count = s.requiredScanCount > 0
          ? s.requiredScanCount
          : s.requiredQRIds.length;
      if (count > 0) {
        result[s.id] = count;
      }
    }
    return result;
  }

  Future<void> deleteSchedule(String id) async {
    await _db
        .collection(AppConstants.schedulesCollection)
        .doc(id)
        .update({'isActive': false});
  }

  // ── Scan Logs ──────────────────────────────────────────────────────────────
  Future<void> saveScanLog(ScanLogModel log) async {
    await _db
        .collection(AppConstants.scanLogsCollection)
        .doc(log.id)
        .set(log.toMap());
  }

  Stream<List<ScanLogModel>> getScanLogsStream(String buildingId,
      {String? watchmanId, int limit = 500}) {
    Query query = _db
        .collection(AppConstants.scanLogsCollection)
        .where('buildingId', isEqualTo: buildingId);
    return query.snapshots().map((snap) {
      var list = snap.docs
          .map((d) =>
              ScanLogModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList();
      if (watchmanId != null) {
        list = list.where((l) => l.watchmanId == watchmanId).toList();
      }
      list.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      if (list.length > limit) list = list.take(limit).toList();
      return list;
    });
  }

  Future<List<ScanLogModel>> getTodayScans(
      String buildingId, String watchmanId) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final snap = await _db
        .collection(AppConstants.scanLogsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('watchmanId', isEqualTo: watchmanId)
        .get();
    var list =
        snap.docs.map((d) => ScanLogModel.fromMap(d.data(), d.id)).toList();
    list = list
        .where((l) =>
            l.scannedAt.isAfter(startOfDay) && l.scannedAt.isBefore(endOfDay))
        .toList();
    list.sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
    return list;
  }

  Future<List<ScanLogModel>> getScanLogsByDateRange(
      String buildingId, DateTime from, DateTime to,
      {String? watchmanId}) async {
    final snap = await _db
        .collection(AppConstants.scanLogsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .get();
    var list =
        snap.docs.map((d) => ScanLogModel.fromMap(d.data(), d.id)).toList();
    list = list
        .where((l) => l.scannedAt.isAfter(from) && l.scannedAt.isBefore(to))
        .toList();
    if (watchmanId != null) {
      list = list.where((l) => l.watchmanId == watchmanId).toList();
    }
    list.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    return list;
  }

  Future<Map<String, dynamic>> getDashboardStats(String buildingId) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      final snap = await _db
          .collection(AppConstants.scanLogsCollection)
          .where('buildingId', isEqualTo: buildingId)
          .get();
      final allLogs =
          snap.docs.map((d) => ScanLogModel.fromMap(d.data(), d.id)).toList();
      final todayLogs = allLogs
          .where((log) =>
              log.scannedAt.isAfter(startOfDay) &&
              log.scannedAt.isBefore(endOfDay))
          .toList();
      final totalScans = todayLogs.length;
      final onTime = todayLogs
          .where((l) => l.status.trim().toLowerCase() == 'ontime')
          .length;
      final late = todayLogs
          .where((l) => l.status.trim().toLowerCase() == 'late')
          .length;
      final roundIds = todayLogs.map((l) => l.roundId).toSet();
      return {
        'totalScansToday': totalScans,
        'onTimeScans': onTime,
        'lateScans': late,
        'completedRounds': roundIds.length
      };
    } catch (e) {
      return {
        'totalScansToday': 0,
        'onTimeScans': 0,
        'lateScans': 0,
        'completedRounds': 0
      };
    }
  }

  // ── Alerts ─────────────────────────────────────────────────────────────────
  Future<void> createAlert(AlertModel alert) async {
    await _db
        .collection(AppConstants.alertsCollection)
        .doc(alert.id)
        .set(alert.toMap());
  }

  Stream<List<AlertModel>> getAlertsStream(String buildingId) {
    return _db
        .collection(AppConstants.alertsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .snapshots()
        .map((snap) {
      var list =
          snap.docs.map((d) => AlertModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (list.length > 50) list = list.take(50).toList();
      return list;
    });
  }

  Future<void> markAlertRead(String alertId) async {
    await _db
        .collection(AppConstants.alertsCollection)
        .doc(alertId)
        .update({'isRead': true});
  }

  Future<void> markAllAlertsRead(String buildingId) async {
    final snap = await _db
        .collection(AppConstants.alertsCollection)
        .where('buildingId', isEqualTo: buildingId)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ── Storage ────────────────────────────────────────────────────────────────
  Future<String?> uploadProfileImage(String userId, File imageFile) async {
    try {
      final ref =
          _storage.ref().child('${AppConstants.profileImagesPath}/$userId.jpg');
      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteProfileImage(String userId) async {
    try {
      await _storage
          .ref()
          .child('${AppConstants.profileImagesPath}/$userId.jpg')
          .delete();
    } catch (_) {}
  }
}
