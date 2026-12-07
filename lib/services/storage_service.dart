import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/supermarket.dart';

class StorageService {
  static const _keySettings = 'app_settings';
  static const _keySupermarkets = 'app_supermarkets';
  static const _keyRecords = 'app_daily_records';
  static const _keyThemeMode = 'app_theme_mode';
  static const _keyHasSeenOnboarding = 'app_has_seen_onboarding';
  static const _keyDriveEmail = 'app_drive_email';
  static const _keyLastDriveBackup = 'app_last_drive_backup';
  static const _keyDriveBackupData = 'app_drive_backup_data';
  static const _keyDemoSeeded = 'app_demo_seeded';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    final service = StorageService(prefs);
    service._cleanupLegacyDummyData();
    return service;
  }

  void _cleanupLegacyDummyData() {
    final raw = _prefs.getString(_keySupermarkets);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        final hasOnlyDummy = list.isNotEmpty &&
            list.every((e) =>
                (e['name'] == 'سوبر ماركت النخبة' || e['name'] == 'سوبر ماركت السلام') &&
                (e['id'] == '1' || e['id'] == '2'));
        if (hasOnlyDummy) {
          _prefs.remove(_keySupermarkets);
        }
      } catch (_) {}
    }
  }

  // Theme Mode
  ThemeMode loadThemeMode() {
    final raw = _prefs.getString(_keyThemeMode);
    if (raw == 'light') return ThemeMode.light;
    if (raw == 'dark') return ThemeMode.dark;
    return ThemeMode.system; // Default is system theme
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    String val = 'system';
    if (mode == ThemeMode.light) val = 'light';
    if (mode == ThemeMode.dark) val = 'dark';
    await _prefs.setString(_keyThemeMode, val);
  }

  // Onboarding
  bool hasSeenOnboarding() {
    return _prefs.getBool(_keyHasSeenOnboarding) ?? false;
  }

  Future<void> setHasSeenOnboarding(bool seen) async {
    await _prefs.setBool(_keyHasSeenOnboarding, seen);
  }

  // Drive Backup Metadata
  String? getDriveEmail() => _prefs.getString(_keyDriveEmail);
  Future<void> setDriveEmail(String email) => _prefs.setString(_keyDriveEmail, email);

  String? getLastDriveBackupTime() => _prefs.getString(_keyLastDriveBackup);
  Future<void> setLastDriveBackupTime(String time) => _prefs.setString(_keyLastDriveBackup, time);

  String? getDriveBackupData() => _prefs.getString(_keyDriveBackupData);
  Future<void> setDriveBackupData(String data) => _prefs.setString(_keyDriveBackupData, data);

  // Demo seeding tracking
  bool hasSeededDemo() => _prefs.getBool(_keyDemoSeeded) ?? false;
  Future<void> setDemoSeeded(bool seeded) => _prefs.setBool(_keyDemoSeeded, seeded);

  // Clear all data
  Future<void> clearAll() async {
    await _prefs.remove(_keySettings);
    await _prefs.remove(_keySupermarkets);
    await _prefs.remove(_keyRecords);
    await _prefs.remove(_keyDriveBackupData);
    await _prefs.remove(_keyLastDriveBackup);
  }

  // Settings
  AppSettings loadSettings() {
    final raw = _prefs.getString(_keySettings);
    if (raw == null) return AppSettings();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(json);
    } catch (_) {
      return AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  // Supermarkets
  List<Supermarket> loadSupermarkets() {
    final raw = _prefs.getString(_keySupermarkets);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => Supermarket.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSupermarkets(List<Supermarket> list) async {
    final raw = jsonEncode(list.map((e) => e.toJson()).toList());
    await _prefs.setString(_keySupermarkets, raw);
  }

  // Daily Records
  Map<String, DailyRecord> loadRecords() {
    final raw = _prefs.getString(_keyRecords);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, DailyRecord>{};
      map.forEach((key, value) {
        result[key] = DailyRecord.fromJson(value as Map<String, dynamic>);
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveRecords(Map<String, DailyRecord> records) async {
    final map = <String, dynamic>{};
    records.forEach((key, value) {
      map[key] = value.toJson();
    });
    await _prefs.setString(_keyRecords, jsonEncode(map));
  }
}
