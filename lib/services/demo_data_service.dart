import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/shift_entry.dart';
import '../models/supermarket.dart';
import 'storage_service.dart';

/// Generates synthetic portfolio demo data for [AppConfig.isDemoMode].
/// Never contains or accesses real user/company records.
class DemoDataService {
  static Future<void> ensureSeeded(StorageService storage) async {
    if (!AppConfig.isDemoMode) return;
    if (storage.hasSeededDemo()) return;
    if (storage.loadSupermarkets().isNotEmpty || storage.loadRecords().isNotEmpty) {
      await storage.setDemoSeeded(true);
      return;
    }
    await applyDemoData(storage);
  }

  static Future<void> applyDemoData(StorageService storage) async {
    final settings = AppSettings(
      monthStartDay: 1,
      monthEndDay: 30,
      weeklyOffDays: const {DateTime.friday, DateTime.saturday},
      morningOfficialStart: const TimeOfDay(hour: 8, minute: 0),
      morningOfficialEnd: const TimeOfDay(hour: 14, minute: 0),
      eveningOfficialStart: const TimeOfDay(hour: 16, minute: 0),
      eveningOfficialEnd: const TimeOfDay(hour: 22, minute: 0),
      fullName: 'موظف تجريبي (Demo)',
      jobTitle: 'منسق مبيعات ميداني',
      employeeId: 'DEMO-101',
      phone: '0500000000',
      companyName: 'شركة نماذج العرض التجريبية',
    );

    final supermarkets = [
      Supermarket(
        id: 'demo_sm_1',
        name: 'فرع المركز التجاري (تجريبي)',
        location: 'المنطقة الوسطى',
        colorValue: 0xFF00695C,
      ),
      Supermarket(
        id: 'demo_sm_2',
        name: 'فرع الواجهة البحرية (تجريبي)',
        location: 'المنطقة الشمالية',
        colorValue: 0xFF0288D1,
      ),
      Supermarket(
        id: 'demo_sm_3',
        name: 'فرع النخبة (تجريبي)',
        location: 'المنطقة الشرقية',
        colorValue: 0xFF6A1B9A,
      ),
    ];

    final records = _generateSampleRecords(supermarkets);

    await storage.saveSettings(settings);
    await storage.saveSupermarkets(supermarkets);
    await storage.saveRecords(records);
    await storage.setDriveEmail('demo@example.com');
    await storage.setDemoSeeded(true);
  }

  static Map<String, DailyRecord> _generateSampleRecords(List<Supermarket> supermarkets) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final records = <String, DailyRecord>{};

    // Seed up to 10 recent working days in the current month (or trailing days if early in month)
    int seededCount = 0;
    for (int offset = 0; offset < 25 && seededCount < 10; offset++) {
      final date = today.subtract(Duration(days: offset));
      if (date.month != today.month && seededCount >= 4) break;
      if (date.weekday == DateTime.friday || date.weekday == DateTime.saturday) continue;

      final smMorning = supermarkets[seededCount % supermarkets.length];
      final smEvening = supermarkets[(seededCount + 1) % supermarkets.length];
      final delayMorning = (seededCount % 3 == 1) ? 15 : 0;
      final delayEvening = (seededCount % 4 == 2) ? 10 : 0;

      final record = DailyRecord(
        date: date,
        morningShift: ShiftEntry(
          supermarketId: smMorning.id,
          actualCheckIn: TimeOfDay(hour: 8, minute: delayMorning),
          actualCheckOut: const TimeOfDay(hour: 14, minute: 0),
          note: delayMorning > 0 ? 'تأخير مروري بسيط (بيانات تجريبية)' : '',
        ),
        eveningShift: (seededCount % 5 == 0)
            ? null
            : ShiftEntry(
                supermarketId: smEvening.id,
                actualCheckIn: TimeOfDay(hour: 16, minute: delayEvening),
                actualCheckOut: const TimeOfDay(hour: 22, minute: 0),
              ),
      );

      records[record.dateKey] = record;
      seededCount++;
    }

    return records;
  }
}
