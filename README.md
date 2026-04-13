# GuardTrack - Building Watchman Management App

A complete Flutter mobile application for managing building watchmen with QR-based gate patrol verification.

---

## Features

### Owner (Admin) Features
- Create & manage watchman accounts (with profile photos)
- Generate 4 unique fixed QR codes for North/South/East/West gates
- Create patrol schedules with time slots, grace periods, and day assignments
- Assign schedules to specific watchmen or all watchmen
- Live dashboard with today's stats (scans, on-time, rounds)
- Scan logs with filtering by watchman
- Real-time alerts for missed/late scans

### Watchman Features
- Secure login with owner-provided credentials
- Scan QR codes at gates in enforced order (N→S→E→W)
- Scanning locked outside scheduled windows
- Visual round progress tracker (4-gate circuit)
- Today's schedule with active window indicator
- Personal scan history with status (on-time/late)

---

## Architecture: MVC + GetX

```
lib/
├── core/
│   ├── constants/        # App constants, strings
│   └── theme/            # AppTheme, colors, gradients
├── data/
│   ├── models/           # UserModel, QRCodeModel, ScheduleModel, ScanLogModel
│   └── services/         # FirebaseService, AuthService
├── modules/
│   ├── auth/             # Login (Controller + View)
│   ├── owner/            # Dashboard, Watchmen, QR, Schedule, Logs
│   ├── watchman/         # Dashboard, Scan, Schedule, History
│   └── splash/           # Splash screen
├── routes/               # AppRoutes + Bindings
├── widgets/              # Reusable widgets (AppAvatar, GradientButton, etc.)
└── main.dart
```

---

## Setup Instructions

### 1. Firebase Setup
```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure Firebase (creates firebase_options.dart automatically)
flutterfire configure
```

Enable in Firebase Console:
- ✅ Authentication → Email/Password
- ✅ Cloud Firestore
- ✅ Firebase Storage

### 2. Firestore Indexes
Create these composite indexes in Firebase Console:

| Collection  | Fields                                          |
|-------------|------------------------------------------------|
| scan_logs   | buildingId ASC, watchmanId ASC, scannedAt DESC |
| scan_logs   | buildingId ASC, scannedAt ASC                  |
| qr_codes    | buildingId ASC, isActive ASC, positionIndex ASC |
| schedules   | buildingId ASC, isActive ASC                   |

### 3. Create Owner Account
```
Firebase Console → Authentication → Add User
Email: owner@building.com
Password: your_password

Firestore → users → {uid}:
{
  "uid": "<firebase_uid>",
  "email": "owner@building.com",
  "name": "Building Owner",
  "phone": "+91 9999999999",
  "role": "owner",
  "buildingId": "<same_as_uid>",  // owner's UID IS the buildingId
  "isActive": true,
  "createdAt": <timestamp>
}
```

### 4. Deploy Firestore Rules
```bash
firebase deploy --only firestore:rules
```

### 5. Android Permissions (already in AndroidManifest.xml)
- CAMERA (for QR scanning)
- INTERNET (Firebase)
- READ/WRITE_EXTERNAL_STORAGE (profile images)

### 6. Run the App
```bash
flutter pub get
flutter run
```

---

## QR Code System

Each building has exactly 4 fixed QR codes. The QR data format is:
```
GT:{buildingId}:{positionIndex}:{qrId}:{timestamp}
```

- **GT:** — GuardTrack identifier prefix
- **buildingId** — Links QR to specific building
- **positionIndex** — 0=North, 1=South, 2=East, 3=West
- **qrId** — Unique UUID (matches Firestore document ID)
- **timestamp** — Creation time (for tracking regenerations)

### Scan Enforcement
1. Must scan in order: North(0) → South(1) → East(2) → West(3)
2. Scanning wrong order shows error with expected gate name
3. Must be within scheduled time window (with grace period)
4. Each gate can only be scanned once per round
5. After all 4 gates = round complete, next round begins

---

## Key Data Models

### UserModel
| Field | Type | Description |
|-------|------|-------------|
| uid | String | Firebase Auth UID |
| email | String | Login email |
| name | String | Display name |
| role | String | 'owner' or 'watchman' |
| buildingId | String | Building they belong to |
| profileImageUrl | String? | Optional profile photo |
| isActive | bool | Account enabled/disabled |

### QRCodeModel
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique QR ID |
| position | String | 'North Gate', etc. |
| positionIndex | int | 0-3, scan order |
| qrData | String | Encoded scan payload |
| buildingId | String | Owner's building |

### ScheduleModel
| Field | Type | Description |
|-------|------|-------------|
| watchmanId | String? | null = all watchmen |
| slots | List\<ScheduleSlot\> | Time windows |
| weekdays | List\<String\> | ['Mon','Tue',...] |

### ScanLogModel (immutable)
| Field | Type | Description |
|-------|------|-------------|
| roundId | String | Groups 4 scans together |
| positionIndex | int | Which gate (0-3) |
| status | String | 'ontime' or 'late' |
| scannedAt | DateTime | Exact scan time |

---

## Dependencies

| Package | Purpose |
|---------|---------|
| get ^4.6.6 | State management, routing, DI |
| firebase_core | Firebase initialization |
| firebase_auth | Authentication |
| cloud_firestore | Database |
| firebase_storage | Profile image storage |
| mobile_scanner | Camera QR scanning |
| qr_flutter | QR code generation/display |
| image_picker | Profile photo selection |
| cached_network_image | Efficient image loading |
| flutter_animate | Smooth animations |
| google_fonts | Poppins font |
| shimmer | Loading placeholders |
| uuid | Unique ID generation |
| intl | Date formatting |
| shared_preferences | Local session storage |

---

## Customization

### Change Gate Names
In `lib/core/constants/app_constants.dart`:
```dart
static const List<String> qrPositions = [
  'North Gate',  // index 0 - first to scan
  'South Gate',  // index 1
  'East Gate',   // index 2
  'West Gate',   // index 3 - last to scan
];
```

### Adjust Grace Period
Default is 10 minutes. Change in `ScheduleSlot`:
```dart
gracePeriodMinutes: 10, // minutes before start time allowed
```

### Add More Gates
Change the list length in `qrPositions` and update the QR generation loop in `QRController.generateAllQRCodes()`.
# vaibhavpatrol
