import 'package:get/get.dart';
import 'package:watchman_app/modules/owner/controllers/owner_management_controller.dart';
import '../modules/splash/splash_controller.dart';
import '../modules/auth/controllers/auth_controller.dart';
import '../modules/owner/controllers/owner_dashboard_controller.dart';
import '../modules/owner/controllers/watchman_management_controller.dart';
import '../modules/owner/controllers/qr_controller.dart';
import '../modules/owner/controllers/schedule_controller.dart';
import '../modules/owner/controllers/scan_logs_controller.dart';
import '../modules/watchman/controllers/watchman_dashboard_controller.dart';
import '../modules/watchman/controllers/scan_controller.dart';
import '../modules/watchman/controllers/scan_history_controller.dart';

// ✅ CORRECT
class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => SplashController());
  }
}

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => AuthController());
  }
}

class OwnerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => OwnerDashboardController());
    Get.lazyPut(() => WatchmanManagementController());
  }
}

class AddWatchmanBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => WatchmanManagementController(), fenix: true);
  }
}

class QRBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => QRController(), fenix: true);
  }
}

class ScheduleBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ScheduleController(), fenix: true);
  }
}

class ScanLogsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ScanLogsController());
  }
}

class WatchmanBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => WatchmanDashboardController());
  }
}

class ScanBinding extends Bindings {
  @override
  void dependencies() {
    // Always create a fresh controller so stale round state never bleeds into a new slot
    Get.delete<ScanController>(force: true);
    Get.lazyPut(() => ScanController());
  }
}

class ScanHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ScanHistoryController());
  }
}

class OwnerManagementBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => OwnerManagementController(), fenix: true);
  }
}

class WebShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => OwnerDashboardController(), fenix: true);
    Get.lazyPut(() => WatchmanManagementController(), fenix: true);
    Get.lazyPut(() => ScheduleController(), fenix: true);
    Get.lazyPut(() => QRController(), fenix: true);
    Get.lazyPut(() => ScanLogsController(), fenix: true);
  }
}
