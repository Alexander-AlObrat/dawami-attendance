import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/supermarket.dart';
import 'storage_service.dart';

class BackupData {
  final AppSettings settings;
  final List<Supermarket> supermarkets;
  final Map<String, DailyRecord> records;
  final DateTime createdAt;
  final String? accountEmail;

  BackupData({
    required this.settings,
    required this.supermarkets,
    required this.records,
    required this.createdAt,
    this.accountEmail,
  });
}

class BackupService {
  // Secret used to derive AES-256 encryption & HMAC keys; pass via --dart-define=BACKUP_SECRET=...
  static const String _appSecret = String.fromEnvironment(
    'BACKUP_SECRET',
    defaultValue: 'DEV_ONLY_CHANGE_BACKUP_SECRET',
  );
  static const String _demoSecret = 'DAWAMI_PUBLIC_DEMO_KEY_NOT_FOR_REAL_DATA';

  static String get _effectiveSecret => AppConfig.isDemoMode ? _demoSecret : _appSecret;
  static String get magicPrefix => AppConfig.isDemoMode ? 'DAWAMI_DEMO_V1' : 'DAWAMI_V1';

  static enc.Key _deriveAesKey() {
    final hash = sha256.convert(utf8.encode('${_effectiveSecret}_AES')).bytes;
    return enc.Key.fromBase64(base64Encode(hash));
  }

  static List<int> _deriveHmacKey() {
    return sha256.convert(utf8.encode('${_effectiveSecret}_HMAC')).bytes;
  }

  static String _computeHmac(String data) {
    final hmac = Hmac(sha256, _deriveHmacKey());
    return hmac.convert(utf8.encode(data)).toString();
  }

  /// Creates an encrypted backup string containing all app data.
  static String createEncryptedBackupString(
    StorageService storage, {
    String? accountEmail,
  }) {
    final settings = storage.loadSettings();
    final supermarkets = storage.loadSupermarkets();
    final records = storage.loadRecords();

    final payload = <String, dynamic>{
      'app': 'dawami_attendance',
      'demo': AppConfig.isDemoMode,
      'version': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'accountEmail': AppConfig.isDemoMode ? (accountEmail ?? 'demo@example.com') : accountEmail,
      'settings': settings.toJson(),
      'supermarkets': supermarkets.map((s) => s.toJson()).toList(),
      'records': records.map((k, v) => MapEntry(k, v.toJson())),
    };

    final jsonStr = jsonEncode(payload);
    final key = _deriveAesKey();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(jsonStr, iv: iv);

    final body = '${iv.base64}:${encrypted.base64}';
    final mac = _computeHmac(body);

    return '$magicPrefix:$body:$mac';
  }

  /// Decrypts and validates an encrypted backup string.
  static BackupData decryptBackupString(String encryptedContent) {
    final trimmed = encryptedContent.trim();
    final parts = trimmed.split(':');
    if (parts.length != 4 || parts[0] != magicPrefix) {
      if (AppConfig.isDemoMode && parts.isNotEmpty && parts[0] == 'DAWAMI_V1') {
        throw const FormatException('هذا الإصدار التجريبي (Demo) لا يسمح باستيراد ملفات النسخ الفعلية.');
      }
      throw const FormatException('صيغة الملف غير صالحة أو غير مدعومة من التطبيق.');
    }

    final ivB64 = parts[1];
    final cipherB64 = parts[2];
    final providedMac = parts[3];

    final expectedMac = _computeHmac('$ivB64:$cipherB64');
    if (providedMac != expectedMac) {
      throw const FormatException('فشل التحقق من سلامة النسخة المشفرة أو الملف تالف.');
    }

    final key = _deriveAesKey();
    final iv = enc.IV.fromBase64(ivB64);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final decryptedJson = encrypter.decrypt(enc.Encrypted.fromBase64(cipherB64), iv: iv);

    final map = jsonDecode(decryptedJson) as Map<String, dynamic>;
    if (map['app'] != 'dawami_attendance') {
      throw const FormatException('هذا الملف لا يخص تطبيق نظام الحضور والدوام.');
    }

    final settings = AppSettings.fromJson(map['settings'] as Map<String, dynamic>);

    final rawSupermarkets = map['supermarkets'] as List<dynamic>;
    final supermarkets = rawSupermarkets
        .map((e) => Supermarket.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawRecords = map['records'] as Map<String, dynamic>;
    final records = <String, DailyRecord>{};
    rawRecords.forEach((k, v) {
      records[k] = DailyRecord.fromJson(v as Map<String, dynamic>);
    });

    final createdAt = DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now();

    return BackupData(
      settings: settings,
      supermarkets: supermarkets,
      records: records,
      createdAt: createdAt,
      accountEmail: map['accountEmail'] as String?,
    );
  }

  /// Restores decrypted backup data into local storage.
  static Future<BackupData> restoreFromEncryptedString(
    StorageService storage,
    String encryptedContent,
  ) async {
    final data = decryptBackupString(encryptedContent);
    await storage.saveSettings(data.settings);
    await storage.saveSupermarkets(data.supermarkets);
    await storage.saveRecords(data.records);
    return data;
  }

  /// Writes encrypted backup to a temporary or app documents file and returns its File handle.
  static Future<File> createEncryptedBackupFile(
    StorageService storage, {
    String? accountEmail,
  }) async {
    final encrypted = createEncryptedBackupString(storage, accountEmail: accountEmail);
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final file = File('${dir.path}/dawami_backup_$stamp.dawami');
    await file.writeAsString(encrypted, encoding: utf8);
    return file;
  }
}
