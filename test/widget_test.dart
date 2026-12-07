import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendance_app/config/app_config.dart';
import 'package:attendance_app/models/app_settings.dart';
import 'package:attendance_app/models/daily_record.dart';
import 'package:attendance_app/models/shift_entry.dart';
import 'package:attendance_app/models/supermarket.dart';
import 'package:attendance_app/services/analytics_engine.dart';
import 'package:attendance_app/services/backup_service.dart';
import 'package:attendance_app/services/demo_data_service.dart';
import 'package:attendance_app/services/pdf_report_service.dart';
import 'package:attendance_app/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('AnalyticsEngine calculates attendance hours and delay correctly', () {
    final settings = AppSettings(
      morningOfficialStart: const TimeOfDay(hour: 8, minute: 0),
      morningOfficialEnd: const TimeOfDay(hour: 14, minute: 0),
      eveningOfficialStart: const TimeOfDay(hour: 16, minute: 0),
      eveningOfficialEnd: const TimeOfDay(hour: 22, minute: 0),
      weeklyOffDays: {DateTime.friday},
    );

    final sm = Supermarket(id: '1', name: 'سوبر ماركت السلام');
    final day = DateTime(2026, 11, 1);
    const key = '2026-11-01';

    final records = <String, DailyRecord>{
      key: DailyRecord(
        date: day,
        morningShift: ShiftEntry(
          supermarketId: '1',
          actualCheckIn: const TimeOfDay(hour: 8, minute: 15),
          actualCheckOut: const TimeOfDay(hour: 14, minute: 0),
        ),
      ),
    };

    final summary = AnalyticsEngine.calculate(
      fromDate: day,
      toDate: day,
      records: records,
      settings: settings,
      supermarkets: [sm],
    );

    expect(summary.totalCalendarDays, 1);
    expect(summary.holidayDays, 0);
    expect(summary.workDaysExpected, 1);
    expect(summary.attendedDays, 1);
    expect(summary.totalWorkedHours, 5.75);
    expect(summary.totalDelayMinutes, 15);
  });

  test('BackupService encrypts, verifies HMAC, and decrypts cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();

    // Default supermarkets should be empty (no dummy data)
    expect(storage.loadSupermarkets(), isEmpty);
    expect(storage.loadThemeMode(), ThemeMode.system);

    await storage.saveSupermarkets([
      Supermarket(id: 'sm1', name: 'الفرع الأول', location: 'المركز'),
    ]);

    final encrypted = BackupService.createEncryptedBackupString(
      storage,
      accountEmail: 'test@gmail.com',
    );

    expect(encrypted.startsWith('${BackupService.magicPrefix}:'), isTrue);
    expect(encrypted.contains('الفرع الأول'), isFalse); // Must be encrypted!

    // Clear and restore
    await storage.clearAll();
    expect(storage.loadSupermarkets(), isEmpty);

    final restored = await BackupService.restoreFromEncryptedString(storage, encrypted);
    expect(restored.supermarkets.length, 1);
    expect(restored.supermarkets.first.name, 'الفرع الأول');
    expect(restored.accountEmail, 'test@gmail.com');
    expect(storage.loadSupermarkets().length, 1);

    // Production backups must never be accepted in Demo Mode
    if (AppConfig.isDemoMode) {
      expect(
        () => BackupService.decryptBackupString('DAWAMI_V1:iv:cipher:mac'),
        throwsFormatException,
      );
    }

    // Tampered data must throw FormatException
    expect(
      () => BackupService.decryptBackupString('${encrypted}tampered'),
      throwsFormatException,
    );
  });

  test('DemoDataService seeds synthetic demo data cleanly in Demo Mode', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();

    await DemoDataService.applyDemoData(storage);

    expect(storage.hasSeededDemo(), isTrue);
    expect(storage.loadSupermarkets().length, 3);
    expect(storage.loadRecords(), isNotEmpty);
    expect(storage.loadSettings().employeeId, 'DEMO-101');
  });

  test('PdfReportService generates valid PDF with bundled Arabic fonts and profile', () async {
    await initializeDateFormatting('ar');
    final settings = AppSettings(
      fullName: 'أحمد محمد',
      jobTitle: 'منسق مبيعات',
      employeeId: '1045',
      companyName: 'شركة النخبة',
    );
    final sm = Supermarket(id: '1', name: 'سوبر ماركت الوفاء');
    final day = DateTime(2026, 11, 25);
    final records = {
      '2026-11-25': DailyRecord(
        date: day,
        morningShift: ShiftEntry(
          supermarketId: '1',
          actualCheckIn: const TimeOfDay(hour: 8, minute: 0),
          actualCheckOut: const TimeOfDay(hour: 13, minute: 0),
        ),
      ),
    };

    final summary = AnalyticsEngine.calculate(
      fromDate: day,
      toDate: day,
      records: records,
      settings: settings,
      supermarkets: [sm],
    );

    final bytes = await PdfReportService.generateAttendanceReport(
      summary: summary,
      settings: settings,
      supermarkets: [sm],
    );

    expect(bytes.length, greaterThan(10000));
    // PDF header starts with %PDF-
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
