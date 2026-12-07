import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/app_settings.dart';
import '../services/storage_service.dart';
import 'backup_screen.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  final StorageService storageService;
  final VoidCallback onSettingsUpdated;
  final ValueNotifier<ThemeMode>? themeNotifier;
  final bool isTab;

  const SettingsScreen({
    super.key,
    required this.storageService,
    required this.onSettingsUpdated,
    this.themeNotifier,
    this.isTab = false,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _settings;
  late TextEditingController _monthStartController;
  late TextEditingController _monthEndController;
  late TextEditingController _fullNameController;
  late TextEditingController _jobTitleController;
  late TextEditingController _employeeIdController;
  late TextEditingController _phoneController;
  late TextEditingController _companyController;
  late ThemeMode _selectedThemeMode;

  final Map<int, String> _weekdaysMap = {
    DateTime.saturday: 'السبت',
    DateTime.sunday: 'الأحد',
    DateTime.monday: 'الاثنين',
    DateTime.tuesday: 'الثلاثاء',
    DateTime.wednesday: 'الأربعاء',
    DateTime.thursday: 'الخميس',
    DateTime.friday: 'الجمعة',
  };

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  void _loadLocal() {
    _settings = widget.storageService.loadSettings();
    _monthStartController = TextEditingController(text: _settings.monthStartDay.toString());
    _monthEndController = TextEditingController(text: _settings.monthEndDay.toString());
    _fullNameController = TextEditingController(text: _settings.fullName);
    _jobTitleController = TextEditingController(text: _settings.jobTitle);
    _employeeIdController = TextEditingController(text: _settings.employeeId);
    _phoneController = TextEditingController(text: _settings.phone);
    _companyController = TextEditingController(text: _settings.companyName);
    _selectedThemeMode = widget.storageService.loadThemeMode();
  }

  @override
  void dispose() {
    _monthStartController.dispose();
    _monthEndController.dispose();
    _fullNameController.dispose();
    _jobTitleController.dispose();
    _employeeIdController.dispose();
    _phoneController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({
    required BuildContext context,
    required TimeOfDay initialTime,
    required ValueChanged<TimeOfDay> onSelected,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _changeThemeMode(ThemeMode mode) async {
    setState(() => _selectedThemeMode = mode);
    await widget.storageService.saveThemeMode(mode);
    widget.themeNotifier?.value = mode;
  }

  void _saveSettings() async {
    final startDay = int.tryParse(_monthStartController.text) ?? _settings.monthStartDay;
    final endDay = int.tryParse(_monthEndController.text) ?? _settings.monthEndDay;

    final updated = _settings.copyWith(
      monthStartDay: startDay,
      monthEndDay: endDay,
      fullName: _fullNameController.text.trim(),
      jobTitle: _jobTitleController.text.trim(),
      employeeId: _employeeIdController.text.trim(),
      phone: _phoneController.text.trim(),
      companyName: _companyController.text.trim(),
    );

    await widget.storageService.saveSettings(updated);
    widget.onSettingsUpdated();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ الإعدادات بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
      if (!widget.isTab) {
        Navigator.pop(context);
      }
    }
  }

  void _addSpecificHoliday() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;

    final textController = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة عطلة رسمية / سنوية'),
        content: TextField(
          controller: textController,
          decoration: const InputDecoration(
            labelText: 'اسم العطلة / المناسبة',
            hintText: 'مثال: اليوم الوطني، عيد الفطر...',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textController.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );

    if (title != null && title.isNotEmpty) {
      setState(() {
        final list = List<SpecificHoliday>.from(_settings.specificHolidays);
        list.add(SpecificHoliday(date: date, title: title));
        _settings = _settings.copyWith(specificHolidays: list);
      });
    }
  }

  void _removeSpecificHoliday(int index) {
    setState(() {
      final list = List<SpecificHoliday>.from(_settings.specificHolidays);
      list.removeAt(index);
      _settings = _settings.copyWith(specificHolidays: list);
    });
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('yyyy/MM/dd', 'ar');

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات العامة والنسخ'),
        actions: [
          IconButton(
            tooltip: 'حفظ الإعدادات',
            icon: const Icon(Icons.check),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // الملف الشخصي (يظهر في الكشف المطبوع)
          _buildSectionHeader('الملف الشخصي (يظهر في تقارير PDF)', Icons.person_outline_rounded),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      hintText: 'مثال: أحمد محمد علي',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _jobTitleController,
                          decoration: const InputDecoration(
                            labelText: 'المسمى الوظيفي',
                            hintText: 'مثال: منسق مبيعات',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.work_outline),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _employeeIdController,
                          decoration: const InputDecoration(
                            labelText: 'الرقم الوظيفي',
                            hintText: 'اختياري',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.numbers),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _companyController,
                          decoration: const InputDecoration(
                            labelText: 'الجهة / الشركة',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.business_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // القسم صفر: مظهر التطبيق والنسخ الاحتياطي
          _buildSectionHeader('المظهر والسمة', Icons.palette_outlined),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('اختر وضع الإضاءة المناسب:', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('النظام', style: TextStyle(fontSize: 12)),
                        icon: Icon(Icons.brightness_auto, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('فاتح', style: TextStyle(fontSize: 12)),
                        icon: Icon(Icons.light_mode, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('داكن', style: TextStyle(fontSize: 12)),
                        icon: Icon(Icons.dark_mode, size: 18),
                      ),
                    ],
                    selected: {_selectedThemeMode},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        _changeThemeMode(set.first);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // بطاقة الوصول السريع للنسخ الاحتياطي والدليل التعريفي
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE0F2F1),
                    child: Icon(Icons.enhanced_encryption, color: Color(0xFF00695C)),
                  ),
                  title: const Text('النسخ الاحتياطي المشفر والاستيراد', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('حفظ واسترجاع مشفر على الهاتف أو عبر Google Drive'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BackupScreen(
                        storageService: widget.storageService,
                        onDataRestored: () {
                          setState(_loadLocal);
                          widget.onSettingsUpdated();
                        },
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(Icons.help_outline, color: Color(0xFF1565C0)),
                  ),
                  title: const Text('عرض الدليل التعريفي للتطبيق', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('إعادة استعراض خطوات الاستخدام الأساسية'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => OnboardingScreen(
                        storageService: widget.storageService,
                        isReplay: true,
                        onFinished: () => Navigator.pop(ctx),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // القسم الأول: دورة الشهر
          _buildSectionHeader('دورة الشهر المحاسبية / الدوامية', Icons.calendar_month),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'حدد يوم بداية ونهاية الشهر (مثلاً من 1 إلى 30، أو من 25 إلى 24):',
                    style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _monthStartController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'يوم البداية',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.play_arrow),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _monthEndController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'يوم النهاية',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.stop),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // القسم الثاني: العطل الأسبوعية
          _buildSectionHeader('العطل الأسبوعية الثابتة', Icons.weekend),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _weekdaysMap.entries.map((entry) {
                  final isSelected = _settings.weeklyOffDays.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        final set = Set<int>.from(_settings.weeklyOffDays);
                        if (selected) {
                          set.add(entry.key);
                        } else {
                          set.remove(entry.key);
                        }
                        _settings = _settings.copyWith(weeklyOffDays: set);
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // القسم الثالث: أوقات الدوام الرسمية
          _buildSectionHeader('أوقات الدوام الرسمية العامة', Icons.access_time),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('الفترة الصباحية (الرسمية)', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      'من ${_settings.morningOfficialStart.format(context)} إلى ${_settings.morningOfficialEnd.format(context)} (${_settings.officialMorningHours.toStringAsFixed(1)} ساعة)',
                    ),
                    trailing: OutlinedButton(
                      child: const Text('تعديل'),
                      onPressed: () {
                        _pickTime(
                          context: context,
                          initialTime: _settings.morningOfficialStart,
                          onSelected: (start) {
                            _pickTime(
                              context: context,
                              initialTime: _settings.morningOfficialEnd,
                              onSelected: (end) {
                                setState(() {
                                  _settings = _settings.copyWith(
                                    morningOfficialStart: start,
                                    morningOfficialEnd: end,
                                  );
                                });
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('الفترة المسائية (الرسمية)', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      'من ${_settings.eveningOfficialStart.format(context)} إلى ${_settings.eveningOfficialEnd.format(context)} (${_settings.officialEveningHours.toStringAsFixed(1)} ساعة)',
                    ),
                    trailing: OutlinedButton(
                      child: const Text('تعديل'),
                      onPressed: () {
                        _pickTime(
                          context: context,
                          initialTime: _settings.eveningOfficialStart,
                          onSelected: (start) {
                            _pickTime(
                              context: context,
                              initialTime: _settings.eveningOfficialEnd,
                              onSelected: (end) {
                                setState(() {
                                  _settings = _settings.copyWith(
                                    eveningOfficialStart: start,
                                    eveningOfficialEnd: end,
                                  );
                                });
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('إجمالي ساعات الدوام اليومي المتوقع:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Chip(
                        label: Text('${_settings.targetDailyHours.toStringAsFixed(1)} ساعات',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // القسم الرابع: العطل الرسمية والسنوية المحددة
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionHeader('العطل الرسمية والسنوية المحددة', Icons.event_available),
              IconButton.filledTonal(
                icon: const Icon(Icons.add),
                tooltip: 'إضافة عطلة محددة',
                onPressed: _addSpecificHoliday,
              ),
            ],
          ),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: _settings.specificHolidays.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text('لا توجد عطل محددة مسبقاً. انقر على + لإضافة عطلة.',
                          style: TextStyle(color: Theme.of(context).hintColor)),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _settings.specificHolidays.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final h = _settings.specificHolidays[index];
                      return ListTile(
                        leading: const Icon(Icons.celebration, color: Colors.orange),
                        title: Text(h.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(df.format(h.date)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _removeSpecificHoliday(index),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 24),

          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('حفظ كافة الإعدادات'),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _saveSettings,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_forever, color: Colors.red),
            label: const Text('تصفير ومسح كافة البيانات المسجلة', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Colors.red),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('تأكيد مسح البيانات'),
                  content: const Text(
                      'هل أنت متأكد من رغبتك في حذف كافة السوبرات، السجلات والإعدادات والبدء من جديد تماماً؟'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('مسح الكل'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await widget.storageService.clearAll();
                setState(_loadLocal);
                widget.onSettingsUpdated();
                messenger.showSnackBar(
                  const SnackBar(content: Text('تم مسح وتصفير كافة البيانات بنجاح'), backgroundColor: Colors.red),
                );
                if (!widget.isTab) {
                  navigator.pop();
                }
              }
            },
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'الإصدار 1.1.0-beta.3 (Build 4)',
              style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }
}
