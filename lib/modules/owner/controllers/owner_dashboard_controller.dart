import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../routes/app_routes.dart';

class OwnerDashboardController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  final RxBool isLoading = false.obs;
  final RxMap<String, dynamic> stats = <String, dynamic>{}.obs;
  final RxList<AlertModel> alerts = <AlertModel>[].obs;
  final RxInt unreadAlerts = 0.obs;

  UserModel? get currentUser => _authService.currentUser.value;

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    return user.buildingId ?? user.uid;
  }

  @override
  void onInit() {
    super.onInit();
    _loadStats();
    _listenAlerts();
  }

  Future<void> _loadStats() async {
    if (buildingId.isEmpty) return;
    isLoading.value = true;
    try {
      final data = await _firebaseService.getDashboardStats(buildingId);
      stats.assignAll(data);
    } catch (e) {
      debugPrint('❌ Load stats error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _listenAlerts() {
    if (buildingId.isEmpty) return;
    _firebaseService.getAlertsStream(buildingId).listen(
      (list) {
        alerts.assignAll(list);
        unreadAlerts.value = list.where((a) => !a.isRead).length;
        debugPrint('🔔 Alerts: ${list.length} (unread: ${unreadAlerts.value})');
      },
      onError: (e) => debugPrint('❌ Alerts stream error: $e'),
    );
  }

  Future<void> refreshStats() => _loadStats();

  Future<void> markAlertRead(String alertId) async {
    await _firebaseService.markAlertRead(alertId);
  }

  Future<void> markAllRead() async {
    await _firebaseService.markAllAlertsRead(buildingId);
  }

  Future<void> signOut() async {
    await _authService.signOut();
    Get.offAllNamed(AppRoutes.login);
  }
}
