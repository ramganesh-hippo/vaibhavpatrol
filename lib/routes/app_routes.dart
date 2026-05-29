import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:watchman_app/modules/owner/views/add_owner_view.dart';
import 'package:watchman_app/modules/owner/views/manage_owners_view.dart';
import '../web/web_shell.dart';
import '../modules/splash/splash_view.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/owner/views/owner_dashboard_view.dart';
import '../modules/owner/views/manage_watchmen_view.dart';
import '../modules/owner/views/add_watchman_view.dart';
import '../modules/owner/views/manage_qr_view.dart';
import '../modules/owner/views/schedule_view.dart';
import '../modules/owner/views/scan_logs_view.dart';
import '../modules/owner/views/watchman_detail_view.dart';
import '../modules/watchman/views/watchman_dashboard_view.dart';
import '../modules/watchman/views/scan_view.dart';
import '../modules/watchman/views/my_schedule_view.dart';
import '../modules/watchman/views/scan_history_view.dart';
import 'app_bindings.dart';

class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';

  // Owner routes
  static const ownerDashboard = '/owner/dashboard';
  static const manageWatchmen = '/owner/watchmen';
  static const addWatchman = '/owner/add-watchman';
  static const watchmanDetail = '/owner/watchman-detail';
  static const manageQR = '/owner/qr-codes';
  static const schedules = '/owner/schedules';
  static const scanLogs = '/owner/scan-logs';

  // Watchman routes
  static const watchmanDashboard = '/watchman/dashboard';
  static const scan = '/watchman/scan';
  static const mySchedule = '/watchman/schedule';
  static const scanHistory = '/watchman/history';
  static const manageOwners = '/owner/manage-owners';
  static const addOwner = '/owner/add-owner';

  // Web shell (owner web app)
  static const web = '/web';

  static final pages = [
    GetPage(
      name: splash,
      page: () => const SplashView(),
      // binding: SplashBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: login,
      page: () => const LoginView(),
      binding: AuthBinding(),
      transition: Transition.fadeIn,
    ),
    // Owner
    GetPage(
      name: ownerDashboard,
      page: () => const OwnerDashboardView(),
      binding: OwnerBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: manageWatchmen,
      page: () => const ManageWatchmenView(),
      binding: OwnerBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: addWatchman,
      page: () => const AddWatchmanView(),
      binding: AddWatchmanBinding(),
      transition: Transition.downToUp,
    ),
    GetPage(
      name: watchmanDetail,
      page: () => const WatchmanDetailView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: manageQR,
      page: () => const ManageQRView(),
      binding: QRBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: schedules,
      page: () => const ScheduleView(),
      binding: ScheduleBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: scanLogs,
      page: () => const ScanLogsView(),
      binding: ScanLogsBinding(),
      transition: Transition.rightToLeft,
    ),
    // Watchman
    GetPage(
      name: watchmanDashboard,
      page: () => const WatchmanDashboardView(),
      binding: WatchmanBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: scan,
      page: () => const ScanView(),
      binding: ScanBinding(),
      transition: Transition.upToDown,
    ),
    GetPage(
      name: mySchedule,
      page: () => const MyScheduleView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: scanHistory,
      page: () => const ScanHistoryView(),
      binding: ScanHistoryBinding(),
      transition: Transition.rightToLeft,
    ),

    GetPage(
      name: manageOwners,
      page: () => const ManageOwnersView(),
      binding: OwnerManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: addOwner,
      page: () => const AddOwnerView(),
      binding: OwnerManagementBinding(),
      transition: Transition.downToUp,
    ),
    // Web shell — owner only, web platform
    if (kIsWeb)
      GetPage(
        name: web,
        page: () => const WebShell(),
        binding: WebShellBinding(),
        transition: Transition.fadeIn,
      ),
  ];
}
