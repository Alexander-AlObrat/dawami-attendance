# Dawami — Attendance & Multi-Shift Tracking App

A Flutter application for lightweight daily attendance tracking, multi-shift work management, analytics charts, PDF report generation, and encrypted offline backups.

## Features

- **Attendance & Multi-Shift Entry:** Record daily shifts and supermarket visits (`attendance_entry_screen.dart`, `supermarkets_screen.dart`).
- **Analytics Dashboard:** Visual summaries and charts built with `fl_chart` (`dashboard_screen.dart`, `analytics_engine.dart`, `analytics_charts.dart`).
- **PDF Reports:** Generate, preview, and share formatted Arabic-friendly PDF attendance reports using `pdf` and `printing` (`pdf_report_service.dart`, `pdf_preview_screen.dart`).
- **Encrypted Local Backups:** AES-256-CBC + HMAC-SHA256 encrypted `.dawami` backup export/restore (`backup_service.dart`, `backup_screen.dart`).
- **Light & Dark Themes + Localization:** Material 3 UI with `flutter_localizations` and persistent preferences via `shared_preferences`.

## Getting Started

```bash
flutter pub get
flutter run --dart-define-from-file=env.local.json
```

For production builds, provide your backup encryption secret via `--dart-define=BACKUP_SECRET=...` (or `env.local.json`, which is ignored by Git).

## Testing

```bash
flutter analyze
flutter test
```
