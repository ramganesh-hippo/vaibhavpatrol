class AppConstants {
  static const String usersCollection = 'users';
  static const String buildingsCollection = 'buildings';
  static const String locationsCollection = 'locations'; // ✅ NEW
  static const String qrCodesCollection = 'qr_codes';
  static const String schedulesCollection = 'schedules';
  static const String scanLogsCollection = 'scan_logs';
  static const String alertsCollection = 'alerts';

  static const String roleOwner = 'owner';
  static const String roleWatchman = 'watchman';

  static const String statusOnTime = 'ontime';
  static const String statusLate = 'late';
  static const String statusMissed = 'missed';
  static const String statusPending = 'pending';
  static const String statusCompleted = 'completed';

  static const String profileImagesPath = 'profile_images';
  static const String qrImagesPath = 'qr_images';

  static const int gracePeriodMinutes = 10;
  static const int scanTimeoutMinutes = 30;

  static const String prefUserId = 'user_id';
  static const String prefUserRole = 'user_role';
  static const String prefUserEmail = 'user_email';
  static const String prefOnboarded = 'onboarded';

  // Alert types
  static const String alertMissedScan = 'missed_scan';
  static const String alertLateScan = 'late_scan';
  static const String alertIncompleteRound = 'incomplete_round';
}
