import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../services/backup_service.dart';
import '../services/storage_service.dart';

class BackupScreen extends StatefulWidget {
  final StorageService storageService;
  final VoidCallback onDataRestored;

  const BackupScreen({
    super.key,
    required this.storageService,
    required this.onDataRestored,
  });

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isBusy = false;
  String? _lastBackupTime;
  String? _savedEmail;

  @override
  void initState() {
    super.initState();
    _savedEmail = widget.storageService.getDriveEmail();
    _lastBackupTime = widget.storageService.getLastDriveBackupTime();
    if (_savedEmail != null) {
      _emailController.text = _savedEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  Future<void> _saveDriveAccount() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      _showSnack('يرجى إدخال عنوان بريد إلكتروني صحيح لحساب Google Drive', isError: true);
      return;
    }
    await widget.storageService.setDriveEmail(email);
    setState(() => _savedEmail = email);
    _showSnack('تم ربط الحساب ($email) بنجاح');
  }

  Future<void> _uploadToDrive() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      _showSnack('أدخل عنوان البريد الإلكتروني لحساب Drive أولاً', isError: true);
      return;
    }

    setState(() => _isBusy = true);
    try {
      await widget.storageService.setDriveEmail(email);
      final encrypted = BackupService.createEncryptedBackupString(
        widget.storageService,
        accountEmail: email,
      );
      final nowStr = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(DateTime.now());
      await widget.storageService.setDriveBackupData(encrypted);
      await widget.storageService.setLastDriveBackupTime(nowStr);

      final file = await BackupService.createEncryptedBackupFile(
        widget.storageService,
        accountEmail: email,
      );

      setState(() {
        _savedEmail = email;
        _lastBackupTime = nowStr;
      });

      // Share / Save to Google Drive via system sheet
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'نسخة احتياطية مشفرة - نظام الحضور والدوام ($email)',
        text: 'اختر تطبيق Drive لحفظ النسخة المشفرة على حسابك: $email',
      );

      _showSnack('تم تشفير النسخة وتجهيز الرفع لحساب $email');
    } catch (e) {
      _showSnack('حدث خطأ أثناء تجهيز النسخة: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreFromDrive() async {
    final savedVault = widget.storageService.getDriveBackupData();
    final email = _emailController.text.trim();

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد نسخة من Google Drive'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اختر مصدر النسخة الاحتياطية المشفرة:'),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('الحساب: $email', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ],
        ),
        actions: [
          if (savedVault != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'vault'),
              child: const Text('استعادة آخر نسخة مرتبطة بالحساب'),
            ),
          FilledButton.icon(
            icon: const Icon(Icons.add_to_drive, size: 18),
            label: const Text('اختيار ملف من Drive'),
            onPressed: () => Navigator.pop(ctx, 'picker'),
          ),
        ],
      ),
    );

    if (choice == 'vault' && savedVault != null) {
      await _processEncryptedRestore(savedVault);
    } else if (choice == 'picker') {
      await _importFromFilePicker();
    }
  }

  Future<void> _exportLocalEncryptedFile() async {
    setState(() => _isBusy = true);
    try {
      final encryptedStr = BackupService.createEncryptedBackupString(widget.storageService);
      final bytes = Uint8List.fromList(utf8.encode(encryptedStr));
      final now = DateTime.now();
      final fileName =
          'dawami_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.dawami';

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ النسخة المشفرة على الهاتف',
        fileName: fileName,
        bytes: bytes,
      );

      if (savedPath != null) {
        // On desktop platforms, saveFile returns the path without writing bytes automatically
        if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
          await File(savedPath).writeAsBytes(bytes);
        }
        _showSnack('تم حفظ النسخة المشفرة بنجاح على الجهاز');
      }
    } catch (e) {
      // Fallback to share sheet if direct save isn't supported
      try {
        final file = await BackupService.createEncryptedBackupFile(widget.storageService);
        await Share.shareXFiles([XFile(file.path)], subject: 'نسخة دوامي المشفرة');
      } catch (e2) {
        _showSnack('تعذر حفظ النسخة: $e2', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _importFromFilePicker() async {
    setState(() => _isBusy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
        dialogTitle: 'اختر ملف النسخة الاحتياطية المشفرة (.dawami)',
      );

      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      final pickedFile = result.files.first;
      String content;
      if (pickedFile.bytes != null) {
        content = utf8.decode(pickedFile.bytes!);
      } else if (pickedFile.path != null) {
        content = await File(pickedFile.path!).readAsString(encoding: utf8);
      } else {
        throw const FormatException('تعذر قراءة الملف المحدد.');
      }

      await _processEncryptedRestore(content);
    } catch (e) {
      _showSnack(e.toString().replaceAll('FormatException: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _processEncryptedRestore(String encryptedContent) async {
    try {
      // Validate before asking confirmation
      final preview = BackupService.decryptBackupString(encryptedContent);
      final df = DateFormat('yyyy/MM/dd hh:mm a', 'ar');

      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تأكيد استيراد النسخة المشفرة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تم فك التشفير والتحقق من سلامة النسخة بنجاح:'),
              const SizedBox(height: 10),
              Text('• تاريخ النسخة: ${df.format(preview.createdAt)}'),
              Text('• عدد السوبرات: ${preview.supermarkets.length}'),
              Text('• عدد سجلات الأيام: ${preview.records.length}'),
              if (preview.accountEmail != null) Text('• الحساب: ${preview.accountEmail}'),
              const SizedBox(height: 10),
              const Text(
                'سيتم استبدال البيانات الحالية ببيانات هذه النسخة. هل تريد المتابعة؟',
                style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('استيراد واستعادة'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await BackupService.restoreFromEncryptedString(widget.storageService, encryptedContent);
        widget.onDataRestored();
        _showSnack('تمت استعادة كافة البيانات بنجاح ✓');
      }
    } catch (e) {
      _showSnack(e.toString().replaceAll('FormatException: ', ''), isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final supermarketsCount = widget.storageService.loadSupermarkets().length;
    final recordsCount = widget.storageService.loadRecords().length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('النسخ الاحتياطي المشفر'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Security Info Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.enhanced_encryption_rounded, color: theme.colorScheme.primary, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'تشفير حصري خاص بالتطبيق (AES-256)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'جميع النسخ الاحتياطية مشفرة بمفتاح سري خاص بالتطبيق والتحقق من السلامة، ولا يمكن فتحها أو قراءتها بأي برنامج آخر.',
                            style: TextStyle(fontSize: 11.5, color: theme.textTheme.bodySmall?.color),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Current Data Summary
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statPill(Icons.storefront, '$supermarketsCount', 'السوبرات'),
                      _statPill(Icons.calendar_today, '$recordsCount', 'الأيام المسجلة'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 1: Google Drive Backup
              _sectionTitle('النسخ الاحتياطي عبر حساب Google Drive', Icons.add_to_drive_rounded, Colors.blue.shade700),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'عنوان حساب Google Drive',
                          hintText: 'example@gmail.com',
                          prefixIcon: const Icon(Icons.alternate_email),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: 'حفظ الحساب',
                            icon: const Icon(Icons.check_circle_outline),
                            onPressed: _saveDriveAccount,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_savedEmail != null || _lastBackupTime != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_savedEmail != null)
                                Text('الحساب المختار: $_savedEmail', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              if (_lastBackupTime != null)
                                Text('آخر نسخ احتياطي: $_lastBackupTime', style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              icon: const Icon(Icons.cloud_upload_rounded),
                              label: const Text('رفع النسخة إلى Drive'),
                              onPressed: _isBusy ? null : _uploadToDrive,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.cloud_download_rounded),
                              label: const Text('استيراد من Drive'),
                              onPressed: _isBusy ? null : _restoreFromDrive,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 2: Local Device Backup
              _sectionTitle('النسخ الاحتياطي المحلي على الهاتف', Icons.smartphone_rounded, Colors.teal.shade700),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'قم بتنزيل ملف مشفر (.dawami) على ذاكرة هاتفك أو استيراده في أي وقت بدون الحاجة للإنترنت.',
                        style: TextStyle(fontSize: 12.5, color: theme.hintColor),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('تنزيل / حفظ نسخة مشفرة على الهاتف'),
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13)),
                        onPressed: _isBusy ? null : _exportLocalEncryptedFile,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.file_open_rounded),
                        label: const Text('استيراد نسخة مشفرة من الهاتف'),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13)),
                        onPressed: _isBusy ? null : _importFromFilePicker,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isBusy)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _statPill(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(label, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
          ],
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color),
        ),
      ],
    );
  }
}
