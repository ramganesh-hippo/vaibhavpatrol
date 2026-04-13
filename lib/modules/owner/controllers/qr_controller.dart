import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/app_snackbar.dart';

class QRController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final RxList<LocationModel> locations = <LocationModel>[].obs;
  final RxList<QRCodeModel> allQRCodes = <QRCodeModel>[].obs;
  final RxMap<String, List<QRCodeModel>> locationQRMap =
      <String, List<QRCodeModel>>{}.obs;

  final RxBool isLoading = false.obs;
  final RxBool isGenerating = false.obs;

  StreamSubscription? _locationSub;
  StreamSubscription? _qrSub;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  int get totalQRCount => allQRCodes.length;
  int get totalLocations => locations.length;

  @override
  void onInit() {
    super.onInit();
    _loadInitialData();
  }

  @override
  void onClose() {
    _locationSub?.cancel();
    _qrSub?.cancel();
    super.onClose();
  }

  Future<void> _loadInitialData() async {
    isLoading.value = true;
    try {
      final locs = await _firebaseService.getLocations(buildingId);
      locations.assignAll(locs);
      final qrs = await _firebaseService.getQRCodes(buildingId);
      allQRCodes.assignAll(qrs);
      _rebuildMap(qrs);
    } catch (e) {
      debugPrint('❌ _loadInitialData: $e');
    } finally {
      isLoading.value = false;
    }
    _listenLocations();
    _listenAllQRCodes();
  }

  void _listenLocations() {
    _locationSub?.cancel();
    _locationSub = _firebaseService.getLocationsStream(buildingId).listen(
          (list) => locations.assignAll(list),
          onError: (e) => debugPrint('❌ locations stream: $e'),
        );
  }

  void _listenAllQRCodes() {
    _qrSub?.cancel();
    _qrSub = _firebaseService.getQRCodesStream(buildingId).listen(
      (list) {
        allQRCodes.assignAll(list);
        _rebuildMap(list);
      },
      onError: (e) => debugPrint('❌ qr stream: $e'),
    );
  }

  void _rebuildMap(List<QRCodeModel> list) {
    final map = <String, List<QRCodeModel>>{};
    for (final qr in list) {
      map.putIfAbsent(qr.locationId, () => []).add(qr);
    }
    for (final k in map.keys) {
      map[k]!.sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
    }
    locationQRMap.assignAll(map);
  }

  List<QRCodeModel> getQRsForLocation(String locationId) {
    final list = locationQRMap[locationId] ?? [];
    return List.from(list)
      ..sort((a, b) => a.positionIndex.compareTo(b.positionIndex));
  }

  // ── Add Location ─────────────────────────────────────────────────
  // ✅ Dialogs are now in the VIEW (manage_qr_view.dart)
  // Controller only handles data operations

  Future<void> addLocation(String name, String desc) async {
    if (name.trim().isEmpty) return;
    isGenerating.value = true;
    try {
      const uuid = Uuid();
      final loc = LocationModel(
        id: uuid.v4(),
        buildingId: buildingId,
        name: name.trim(),
        description: desc.trim().isEmpty ? null : desc.trim(),
        isActive: true,
        createdAt: DateTime.now(),
        sortOrder: locations.length,
      );
      await _firebaseService.saveLocation(loc);
      AppSnackbar.success('Location Added', '${loc.name} created');
    } catch (e) {
      debugPrint('❌ addLocation: $e');
      AppSnackbar.error('Error', 'Failed to add location');
    } finally {
      isGenerating.value = false;
    }
  }

  Future<void> deleteLocation(LocationModel loc) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Delete Location?'),
      content: Text(
          'Delete "${loc.name}"? This removes all ${getQRsForLocation(loc.id).length} QR code(s).'),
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
      for (final qr in getQRsForLocation(loc.id)) {
        await _firebaseService.deleteQRCode(qr.id);
      }
      await _firebaseService.deleteLocation(loc.id);
      AppSnackbar.success('Deleted', '${loc.name} removed');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to delete');
    }
  }

  Future<void> generateQRsForLocation(
    LocationModel location,
    List<String> names,
    List<String> descs,
  ) async {
    isGenerating.value = true;
    try {
      const uuid = Uuid();
      final existing = getQRsForLocation(location.id);
      final startIndex = existing.length;

      for (int i = 0; i < names.length; i++) {
        final name = names[i].trim();
        final desc = descs[i].trim();
        if (name.isEmpty) continue;

        final qrId = uuid.v4();
        final posIndex = startIndex + i;
        final qrData =
            'GT:$buildingId:${location.id}:$posIndex:$qrId:${DateTime.now().millisecondsSinceEpoch}';

        final qr = QRCodeModel(
          id: qrId,
          buildingId: buildingId,
          locationId: location.id,
          locationName: location.name,
          position: name,
          positionIndex: posIndex,
          qrData: qrData,
          isActive: true,
          createdAt: DateTime.now(),
          description: desc.isEmpty ? null : desc,
        );
        await _firebaseService.saveQRCode(qr);
        debugPrint('✅ QR: ${location.name} — $name (#${posIndex + 1})');
      }
      AppSnackbar.success(
          'Generated', '${names.length} QR code(s) added to ${location.name}');
    } catch (e) {
      debugPrint('❌ generateQRs: $e');
      AppSnackbar.error('Error', 'Failed to generate QR codes');
    } finally {
      isGenerating.value = false;
    }
  }

  Future<void> regenerateQRCode(QRCodeModel oldQr) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Regenerate ${oldQr.position}?'),
      content: const Text('Old QR stops working. New one created.'),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel')),
        ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Regenerate')),
      ],
    ));
    if (confirmed != true) return;
    try {
      isGenerating.value = true;
      await _firebaseService.deleteQRCode(oldQr.id);
      const uuid = Uuid();
      final qrId = uuid.v4();
      final qrData =
          'GT:$buildingId:${oldQr.locationId}:${oldQr.positionIndex}:$qrId:${DateTime.now().millisecondsSinceEpoch}';
      await _firebaseService.saveQRCode(QRCodeModel(
        id: qrId,
        buildingId: buildingId,
        locationId: oldQr.locationId,
        locationName: oldQr.locationName,
        position: oldQr.position,
        positionIndex: oldQr.positionIndex,
        qrData: qrData,
        isActive: true,
        createdAt: DateTime.now(),
        description: oldQr.description,
      ));
      AppSnackbar.success('Regenerated', '${oldQr.position} updated');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to regenerate');
    } finally {
      isGenerating.value = false;
    }
  }

  Future<void> deleteQRCode(QRCodeModel qr) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Delete QR Code?'),
      content: Text('Delete "${qr.position}"?'),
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
      await _firebaseService.deleteQRCode(qr.id);
      AppSnackbar.success('Deleted', '${qr.position} removed');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to delete');
    }
  }

  Future<void> updateQRName(QRCodeModel qr, String name, String desc) async {
    if (name.trim().isEmpty) return;
    try {
      await _firebaseService.updateQRCodeName(qr.id, name.trim(), desc.trim());
      AppSnackbar.success('Updated', 'Checkpoint updated');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to update');
    }
  }

  Color getLocationColor(int index) {
    final colors = [
      const Color(0xFF1565C0),
      const Color(0xFF2E7D32),
      const Color(0xFFE65100),
      const Color(0xFF6A1B9A),
      const Color(0xFFC62828),
      const Color(0xFF00838F),
      const Color(0xFF4527A0),
      const Color(0xFF558B2F),
    ];
    return colors[index % colors.length];
  }

  Color getQRColor(int index) {
    final colors = [
      const Color(0xFF1976D2),
      const Color(0xFF388E3C),
      const Color(0xFFF57C00),
      const Color(0xFF7B1FA2),
      const Color(0xFFD32F2F),
      const Color(0xFF0097A7),
    ];
    return colors[index % colors.length];
  }
}
