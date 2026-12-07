[العربية](README.ar.md) | English

# Dawami — Attendance & Multi-Shift Tracker | دوامي

> **A lightweight, fast Flutter application for daily attendance tracking, multi-shift scheduling, analytics charts, PDF reporting, and encrypted local backups.**  
> **Developed by Eskander AlObrat**

[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Windows%20%7C%20Web-blue.svg)](#)
[![Framework](https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203-02569B.svg)](#)
[![Security](https://img.shields.io/badge/Backup-AES--256--CBC%20%2B%20HMAC-green.svg)](#)
[![Mode](https://img.shields.io/badge/Edition-Public%20Demo%20Mode-orange.svg)](#)
[![Version](https://img.shields.io/badge/Version-1.1.0-purple.svg)](https://github.com/Alexander-AlObrat/dawami-attendance/releases)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-red.svg)](./LICENSE)

---

## 📥 Download Latest Releases (Windows & Android)

Builds are automatically compiled by **GitHub Actions** and published under **Releases** whenever a version tag (e.g., `v1.1.0`) is pushed:

| Platform | Download |
|---|---|
| **Windows (x64)** | [![Download Windows](https://img.shields.io/badge/Download-Windows%20(.zip)-0078D6?style=for-the-badge&logo=windows)](https://github.com/Alexander-AlObrat/dawami-attendance/releases/latest/download/dawami-attendance-windows-x64.zip) |
| **Android (APK)** | [![Download Android](https://img.shields.io/badge/Download-Android%20(.apk)-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Alexander-AlObrat/dawami-attendance/releases/latest/download/dawami-attendance-android.apk) |
| **All Releases** | [View All Releases](https://github.com/Alexander-AlObrat/dawami-attendance/releases) |

---

## 🔒 Copyright & Portfolio Notice

**All Rights Reserved © 2026 Eskander AlObrat.**  
This repository is made publicly visible strictly as a **portfolio and proof-of-work showcase**.  
This is **NOT** open-source software. Copying, modifying, distributing, or using this source code (personally or commercially) without explicit prior written permission from the author is strictly prohibited. See [`LICENSE`](./LICENSE).

> **Demo Mode Isolation:** Public builds and GitHub Releases default to `DEMO_MODE=true`, pre-loading synthetic sample locations and attendance logs (`DemoDataService`), using an isolated demo backup prefix (`DAWAMI_DEMO_V1`), and rejecting real production backup files (`DAWAMI_V1`) so no real data can ever be exposed.

---

## ✨ Key Features

- **Multi-Shift Attendance Logging:** Track morning and evening shifts, official vs. actual check-in/out times, and location assignments (`attendance_entry_screen.dart`, `supermarkets_screen.dart`).
- **Analytics Engine & Interactive Charts:** Compute worked hours, expected workdays, holidays, and delay minutes with `fl_chart` visualizations (`analytics_engine.dart`, `analytics_charts.dart`, `dashboard_screen.dart`).
- **Arabic-Ready PDF Reports:** Generate, preview, print, and share structured PDF attendance reports with bundled `Amiri` Arabic fonts (`pdf_report_service.dart`, `pdf_preview_screen.dart`).
- **Encrypted Offline Backups (`.dawami`):** Export and restore local backups protected with **AES-256-CBC** encryption and **HMAC-SHA256** integrity verification (`backup_service.dart`, `backup_screen.dart`).
- **Themes & Localization:** Material 3 Light/Dark/System themes, Arabic localization (`flutter_localizations`), onboarding flow, and animated skeleton loaders (`home_shell.dart`, `settings_screen.dart`, `skeleton_loader.dart`).

---

## 🏗️ Architecture

```text
lib/
├── main.dart                         # App bootstrap, Material 3 themes, localization
├── models/                           # AppSettings, DailyRecord, ShiftEntry, Supermarket
├── services/                         # StorageService, AnalyticsEngine, BackupService, PdfReportService
├── screens/                          # Splash, Onboarding, HomeShell, Dashboard, Entry, Supermarkets, PDF, Backup, Settings
└── widgets/                          # AnalyticsCharts, SkeletonLoader
```

---

## 🚀 Getting Started (Local Development)

```bash
flutter pub get
flutter run --dart-define-from-file=env.local.json
```

For production builds, pass your backup encryption secret via `--dart-define=BACKUP_SECRET=...` (or create a local gitignored `env.local.json`).

---

## 🧪 Tests & CI/CD

Run static analysis and unit tests locally:
```bash
flutter analyze
flutter test
```

Every push to `main` runs `flutter analyze` and `flutter test` via GitHub Actions, and pushing any `v*` tag automatically builds and publishes Windows and Android releases.
