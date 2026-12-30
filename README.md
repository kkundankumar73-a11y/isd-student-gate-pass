# ISD Student Gate Pass (Simple Edition)

**International School of Dumka** — *Truth, Harmony & Excellence*

A simple, fast, offline-first cross-platform **Android & iOS** mobile application built with Flutter (zero external server or cloud setup required).

## Key Features Included

- **Official ISD Branding**: Official ISD shield logo, Bottle Green / Golden Yellow / White theme, and **English & Hindi (हिंदी)** instant switch.
- **Staff Roles & PIN Login**:
  - Super Admin (Principal): PIN `1111`
  - Main Gate Security Guard: PIN `2222`
  - Hostel Gate Security Guard: PIN `2223`
  - Hostel Warden: PIN `3333`
  - Reception Staff: PIN `4444`
  - Management / Director: PIN `5555`
- **Live Dashboard**: All 10 colour-coded status counters (Inside Campus, Outside Campus, Not Returned by 6 PM, Visitors Inside, Total Hostel Students, Gone Home, Market, Medical, Check-Outs Today, Check-Ins Today) + large **CHECK-OUT** & **CHECK-IN** buttons.
- **Student Check-Out & Digital Gate Pass**:
  - Instant search by Hostel Roll Number, Name, Admission No, or Class
  - Automatic verification against the Authorised Parents database
  - Red warning & Management PIN gate (`1111`/`5555`) for unauthorised guardians
  - Special `STUDENT IS GOING HOME ALONE` checkbox (requires prior consent + management approval)
  - Finger digital signature pad + QR Digital Gate Pass with unique Pass Number
- **Smart 6:00 PM IST Return Reminder**:
  - Automatically disables 6 PM reminder when a student goes **Home**
  - Alerts Principal, Management, Hostel Warden & Security for Market / Medical / Personal / Official checkouts not returned by 6:00 PM IST (configurable time in Settings)
  - Automatically removes student from overdue list upon Check-In
- **Visitor Entry & Exit**: Separate Management Meeting & Student Visit tracking (meeting a student inside campus never triggers a student check-out).
- **Daily Reports**: Export Daily Movement, Outside, Overdue, Home, Market, Medical, Going Alone, Visitor, and Staff reports in **PDF**, **Excel (.xls)**, and **CSV**.
- **Offline Mode & Simple Multi-Device Sync**: Works offline and supports JSON backup/merge sync across multiple guard phones.

## Building & Running

- **Android APK (already built)**:
  `build/app/outputs/flutter-apk/app-release.apk`
- **Run tests**:
  ```bash
  flutter test
  ```
- **iOS Build (on macOS with Xcode)**:
  ```bash
  flutter pub get
  flutter build ios --release
  ```
