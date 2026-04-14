import 'package:cloud_firestore/cloud_firestore.dart';

// ─── USER MODEL ───────────────────────────────────────────────────────────────
class UserModel {
  final String uid;
  final String email;
  final String name;
  final String phone;
  final String role;
  final String? profileImageUrl;
  final String? buildingId;
  final bool isActive;
  final DateTime createdAt;
  final String? fcmToken;
  final String? tempPassword;

  String get resolvedBuildingId => buildingId ?? uid;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.phone,
    required this.role,
    this.profileImageUrl,
    this.buildingId,
    this.isActive = true,
    required this.createdAt,
    this.fcmToken,
    this.tempPassword,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      role: map['role'] ?? 'watchman',
      profileImageUrl: map['profileImageUrl'],
      buildingId: map['buildingId'],
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fcmToken: map['fcmToken'],
      tempPassword: map['tempPassword'],
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'name': name,
        'phone': phone,
        'role': role,
        'profileImageUrl': profileImageUrl,
        'buildingId': buildingId,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
        'fcmToken': fcmToken,
        if (tempPassword != null) 'tempPassword': tempPassword,
      };

  UserModel copyWith({
    String? name,
    String? phone,
    String? profileImageUrl,
    bool? isActive,
    String? fcmToken,
  }) =>
      UserModel(
        uid: uid,
        email: email,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        role: role,
        profileImageUrl: profileImageUrl ?? this.profileImageUrl,
        buildingId: buildingId,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        fcmToken: fcmToken ?? this.fcmToken,
      );

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }
}

// ─── LOCATION MODEL ───────────────────────────────────────────────────────────
// ✅ NEW: A location groups multiple QR checkpoints (e.g. "Block A", "Parking")
class LocationModel {
  final String id;
  final String buildingId;
  final String name; // e.g. "Block A", "Parking Zone"
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final int sortOrder;

  LocationModel({
    required this.id,
    required this.buildingId,
    required this.name,
    this.description,
    this.isActive = true,
    required this.createdAt,
    this.sortOrder = 0,
  });

  factory LocationModel.fromMap(Map<String, dynamic> map, String id) {
    return LocationModel(
      id: id,
      buildingId: map['buildingId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'],
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sortOrder: map['sortOrder'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'name': name,
        'description': description,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
        'sortOrder': sortOrder,
      };
}

// ─── QR CODE MODEL ────────────────────────────────────────────────────────────
class QRCodeModel {
  final String id;
  final String buildingId;
  final String locationId; // ✅ which location this QR belongs to
  final String locationName; // ✅ cached location name for display
  final String position; // checkpoint name within location
  final int positionIndex; // scan order within location
  final String qrData;
  final bool isActive;
  final DateTime createdAt;
  final String? description;

  QRCodeModel({
    required this.id,
    required this.buildingId,
    required this.locationId,
    required this.locationName,
    required this.position,
    required this.positionIndex,
    required this.qrData,
    this.isActive = true,
    required this.createdAt,
    this.description,
  });

  factory QRCodeModel.fromMap(Map<String, dynamic> map, String id) {
    return QRCodeModel(
      id: id,
      buildingId: map['buildingId'] ?? '',
      locationId: map['locationId'] ?? '',
      locationName: map['locationName'] ?? '',
      position: map['position'] ?? '',
      positionIndex: map['positionIndex'] ?? 0,
      qrData: map['qrData'] ?? '',
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      description: map['description'],
    );
  }

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'locationId': locationId,
        'locationName': locationName,
        'position': position,
        'positionIndex': positionIndex,
        'qrData': qrData,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
        'description': description,
      };

  String get displayName => '$locationName — $position';
}

// ─── SCHEDULE MODEL ───────────────────────────────────────────────────────────
class ScheduleModel {
  final String id;
  final String buildingId;
  final String? watchmanId;
  final String title;
  final List<ScheduleSlot> slots;
  final List<String> weekdays;
  final bool isActive;
  final DateTime createdAt;
  final String? locationId; // ✅ assigned location
  final String? locationName; // cached
  final List<String> requiredQRIds;
  final int requiredScanCount;

  ScheduleModel({
    required this.id,
    required this.buildingId,
    this.watchmanId,
    required this.title,
    required this.slots,
    required this.weekdays,
    this.isActive = true,
    required this.createdAt,
    this.locationId,
    this.locationName,
    this.requiredQRIds = const [],
    this.requiredScanCount = 0,
  });

  bool get hasSpecificQRCodes => requiredQRIds.isNotEmpty;

  factory ScheduleModel.fromMap(Map<String, dynamic> map, String id) {
    return ScheduleModel(
      id: id,
      buildingId: map['buildingId'] ?? '',
      watchmanId: map['watchmanId'],
      title: map['title'] ?? '',
      slots: (map['slots'] as List<dynamic>? ?? [])
          .map((s) => ScheduleSlot.fromMap(s))
          .toList(),
      weekdays: List<String>.from(map['weekdays'] ?? []),
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      locationId: map['locationId'],
      locationName: map['locationName'],
      requiredQRIds: List<String>.from(map['requiredQRIds'] ?? []),
      requiredScanCount: map['requiredScanCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'watchmanId': watchmanId,
        'title': title,
        'slots': slots.map((s) => s.toMap()).toList(),
        'weekdays': weekdays,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
        'locationId': locationId,
        'locationName': locationName,
        'requiredQRIds': requiredQRIds,
        'requiredScanCount': requiredScanCount,
      };
}

// ─── SCHEDULE SLOT ────────────────────────────────────────────────────────────
class ScheduleSlot {
  final String startTime;
  final String endTime;
  final int gracePeriodMinutes;

  ScheduleSlot({
    required this.startTime,
    required this.endTime,
    this.gracePeriodMinutes = 10,
  });

  factory ScheduleSlot.fromMap(Map<String, dynamic> map) => ScheduleSlot(
        startTime: map['startTime'] ?? '00:00',
        endTime: map['endTime'] ?? '00:00',
        gracePeriodMinutes: map['gracePeriodMinutes'] ?? 10,
      );

  Map<String, dynamic> toMap() => {
        'startTime': startTime,
        'endTime': endTime,
        'gracePeriodMinutes': gracePeriodMinutes,
      };

  // For display: slot is active only between actual start and end time
  bool isCurrentlyActive() {
    final now = DateTime.now();
    final parts = startTime.split(':');
    final eParts = endTime.split(':');
    final start = DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
    final end = DateTime(now.year, now.month, now.day, int.parse(eParts[0]),
        int.parse(eParts[1]));
    return now.isAfter(start) && now.isBefore(end);
  }

  // For scan validation: allows scanning within grace period before start
  bool isWithinScanWindow() {
    final now = DateTime.now();
    final parts = startTime.split(':');
    final eParts = endTime.split(':');
    final start = DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
    final end = DateTime(now.year, now.month, now.day, int.parse(eParts[0]),
        int.parse(eParts[1]));
    final grace = start.subtract(Duration(minutes: gracePeriodMinutes));
    return now.isAfter(grace) && now.isBefore(end);
  }

  bool isPast() {
    final now = DateTime.now();
    final eParts = endTime.split(':');
    final end = DateTime(now.year, now.month, now.day, int.parse(eParts[0]),
        int.parse(eParts[1]));
    return now.isAfter(end);
  }
}

// ─── SCAN LOG MODEL ───────────────────────────────────────────────────────────
class ScanLogModel {
  final String id;
  final String watchmanId;
  final String watchmanName;
  final String buildingId;
  final String qrCodeId;
  final String position;
  final String locationId;
  final String locationName;
  final int positionIndex;
  final String scheduleId;
  final DateTime scannedAt;
  final String status; // 'ontime' | 'late' | 'missed'
  final String roundId;
  final int? scanDurationSeconds; // ✅ time from prev scan to this scan

  ScanLogModel({
    required this.id,
    required this.watchmanId,
    required this.watchmanName,
    required this.buildingId,
    required this.qrCodeId,
    required this.position,
    this.locationId = '',
    this.locationName = '',
    required this.positionIndex,
    required this.scheduleId,
    required this.scannedAt,
    required this.status,
    required this.roundId,
    this.scanDurationSeconds,
  });

  factory ScanLogModel.fromMap(Map<String, dynamic> map, String id) {
    return ScanLogModel(
      id: id,
      watchmanId: map['watchmanId'] ?? '',
      watchmanName: map['watchmanName'] ?? '',
      buildingId: map['buildingId'] ?? '',
      qrCodeId: map['qrCodeId'] ?? '',
      position: map['position'] ?? '',
      locationId: map['locationId'] ?? '',
      locationName: map['locationName'] ?? '',
      positionIndex: map['positionIndex'] ?? 0,
      scheduleId: map['scheduleId'] ?? '',
      scannedAt: (map['scannedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: (map['status'] ?? 'ontime').toString().trim(),
      roundId: map['roundId'] ?? '',
      scanDurationSeconds: map['scanDurationSeconds'],
    );
  }

  Map<String, dynamic> toMap() => {
        'watchmanId': watchmanId,
        'watchmanName': watchmanName,
        'buildingId': buildingId,
        'qrCodeId': qrCodeId,
        'position': position,
        'locationId': locationId,
        'locationName': locationName,
        'positionIndex': positionIndex,
        'scheduleId': scheduleId,
        'scannedAt': Timestamp.fromDate(scannedAt),
        'status': status,
        'roundId': roundId,
        'scanDurationSeconds': scanDurationSeconds,
      };
}

// ─── ALERT MODEL ─────────────────────────────────────────────────────────────
class AlertModel {
  final String id;
  final String buildingId;
  final String? watchmanId;
  final String watchmanName;
  final String type; // 'missed_scan' | 'late_scan' | 'incomplete_round'
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final String? scheduleId;
  final String? locationName;

  AlertModel({
    required this.id,
    required this.buildingId,
    this.watchmanId,
    this.watchmanName = '',
    required this.type,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.scheduleId,
    this.locationName,
  });

  factory AlertModel.fromMap(Map<String, dynamic> map, String id) => AlertModel(
        id: id,
        buildingId: map['buildingId'] ?? '',
        watchmanId: map['watchmanId'],
        watchmanName: map['watchmanName'] ?? '',
        type: map['type'] ?? '',
        message: map['message'] ?? '',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        isRead: map['isRead'] ?? false,
        scheduleId: map['scheduleId'],
        locationName: map['locationName'],
      );

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'watchmanId': watchmanId,
        'watchmanName': watchmanName,
        'type': type,
        'message': message,
        'createdAt': Timestamp.fromDate(createdAt),
        'isRead': isRead,
        'scheduleId': scheduleId,
        'locationName': locationName,
      };
}
