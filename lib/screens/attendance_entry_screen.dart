import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/shift_entry.dart';
import '../models/supermarket.dart';
import '../services/storage_service.dart';

class AttendanceEntryScreen extends StatefulWidget {
  final DateTime initialDate;
  final StorageService storageService;
  final AppSettings settings;
  final List<Supermarket> supermarkets;
  final VoidCallback onSaved;

  const AttendanceEntryScreen({
    super.key,
    required this.initialDate,
    required this.storageService,
    required this.settings,
    required this.supermarkets,
    required this.onSaved,
  });

  @override
  State<AttendanceEntryScreen> createState() => _AttendanceEntryScreenState();
}

class _AttendanceEntryScreenState extends State<AttendanceEntryScreen> {
  late DateTime _selectedDate;
  bool _isHoliday = false;
  final TextEditingController _holidayNoteController = TextEditingController();

  // Morning shift
  bool _hasMorningShift = true;
  String? _morningSupermarketId;
  TimeOfDay? _morningCheckIn;
  TimeOfDay? _morningCheckOut;
  final TextEditingController _morningNoteController = TextEditingController();

  // Evening shift
  bool _hasEveningShift = true;
  String? _eveningSupermarketId;
  TimeOfDay? _eveningCheckIn;
  TimeOfDay? _eveningCheckOut;
  final TextEditingController _eveningNoteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _loadRecordForDate(_selectedDate);
  }

  @override
  void dispose() {
    _holidayNoteController.dispose();
    _morningNoteController.dispose();
    _eveningNoteController.dispose();
    super.dispose();
  }

  void _loadRecordForDate(DateTime date) {
    final records = widget.storageService.loadRecords();
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final existing = records[key];

    final defaultSmId = widget.supermarkets.isNotEmpty ? widget.supermarkets.first.id : null;
    final isConfigHoliday = widget.settings.isHoliday(date);

    if (existing != null) {
      _isHoliday = existing.isHolidayOverride || isConfigHoliday;
      _holidayNoteController.text = existing.holidayNote ?? (widget.settings.getSpecificHoliday(date)?.title ?? '');

      // Morning
      _hasMorningShift = existing.morningShift != null;
      _morningSupermarketId = existing.morningShift?.supermarketId ?? defaultSmId;
      _morningCheckIn = existing.morningShift?.actualCheckIn;
      _morningCheckOut = existing.morningShift?.actualCheckOut;
      _morningNoteController.text = existing.morningShift?.note ?? '';

      // Evening
      _hasEveningShift = existing.eveningShift != null;
      _eveningSupermarketId = existing.eveningShift?.supermarketId ?? defaultSmId;
      _eveningCheckIn = existing.eveningShift?.actualCheckIn;
      _eveningCheckOut = existing.eveningShift?.actualCheckOut;
      _eveningNoteController.text = existing.eveningShift?.note ?? '';
    } else {
      _isHoliday = isConfigHoliday;
      final specific = widget.settings.getSpecificHoliday(date);
      _holidayNoteController.text = specific?.title ?? (widget.settings.isWeeklyHoliday(date) ? 'عطلة أسبوعية' : '');

      _hasMorningShift = false;
      _morningSupermarketId = defaultSmId;
      _morningCheckIn = null;
      _morningCheckOut = null;
      _morningNoteController.clear();

      _hasEveningShift = false;
      _eveningSupermarketId = defaultSmId;
      _eveningCheckIn = null;
      _eveningCheckOut = null;
      _eveningNoteController.clear();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _loadRecordForDate(picked);
      });
    }
  }

  Future<TimeOfDay?> _selectTime(TimeOfDay initial) async {
    return await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
  }

  double _calcShiftHours(TimeOfDay? start, TimeOfDay? end) {
    if (start == null || end == null) return 0.0;
    final inMin = start.hour * 60 + start.minute;
    final outMin = end.hour * 60 + end.minute;
    if (outMin <= inMin) return 0.0;
    return (outMin - inMin) / 60.0;
  }

  int _calcDelayMinutes(TimeOfDay? checkIn, TimeOfDay officialStart) {
    if (checkIn == null) return 0;
    final actual = checkIn.hour * 60 + checkIn.minute;
    final official = officialStart.hour * 60 + officialStart.minute;
    return (actual > official) ? (actual - official) : 0;
  }

  void _saveRecord() async {
    if (!_isHoliday && _hasMorningShift) {
      if (_morningSupermarketId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى اختيار السوبر ماركت للفترة الصباحية'), backgroundColor: Colors.red),
        );
        return;
      }
      if (_morningCheckIn == null || _morningCheckOut == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى تحديد وقت الدخول ووقت الخروج للفترة الصباحية'), backgroundColor: Colors.red),
        );
        return;
      }
      if (_calcShiftHours(_morningCheckIn, _morningCheckOut) <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('وقت الخروج يجب أن يكون بعد وقت الدخول في الفترة الصباحية'), backgroundColor: Colors.red),
        );
        return;
      }
    }

    if (!_isHoliday && _hasEveningShift) {
      if (_eveningSupermarketId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى اختيار السوبر ماركت للفترة المسائية'), backgroundColor: Colors.red),
        );
        return;
      }
      if (_eveningCheckIn == null || _eveningCheckOut == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى تحديد وقت الدخول ووقت الخروج للفترة المسائية'), backgroundColor: Colors.red),
        );
        return;
      }
      if (_calcShiftHours(_eveningCheckIn, _eveningCheckOut) <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('وقت الخروج يجب أن يكون بعد وقت الدخول في الفترة المسائية'), backgroundColor: Colors.red),
        );
        return;
      }
    }

    final records = widget.storageService.loadRecords();
    final key =
        '${_selectedDate.year.toString().padLeft(4, '0')}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    ShiftEntry? morning;
    if (!_isHoliday && _hasMorningShift && _morningSupermarketId != null && _morningCheckIn != null && _morningCheckOut != null) {
      morning = ShiftEntry(
        supermarketId: _morningSupermarketId!,
        actualCheckIn: _morningCheckIn,
        actualCheckOut: _morningCheckOut,
        note: _morningNoteController.text.trim(),
      );
    }

    ShiftEntry? evening;
    if (!_isHoliday && _hasEveningShift && _eveningSupermarketId != null && _eveningCheckIn != null && _eveningCheckOut != null) {
      evening = ShiftEntry(
        supermarketId: _eveningSupermarketId!,
        actualCheckIn: _eveningCheckIn,
        actualCheckOut: _eveningCheckOut,
        note: _eveningNoteController.text.trim(),
      );
    }

    final newRecord = DailyRecord(
      date: _selectedDate,
      isHolidayOverride: _isHoliday,
      holidayNote: _isHoliday ? _holidayNoteController.text.trim() : null,
      morningShift: morning,
      eveningShift: evening,
    );

    records[key] = newRecord;
    await widget.storageService.saveRecords(records);
    widget.onSaved();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ سجل الدوام بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE، yyyy/MM/dd', 'ar');
    final morningHours = _calcShiftHours(_morningCheckIn, _morningCheckOut);
    final eveningHours = _calcShiftHours(_eveningCheckIn, _eveningCheckOut);
    final totalHours = (!_isHoliday) ? ((_hasMorningShift ? morningHours : 0) + (_hasEveningShift ? eveningHours : 0)) : 0.0;

    final morningDelay = _calcDelayMinutes(_morningCheckIn, widget.settings.morningOfficialStart);
    final eveningDelay = _calcDelayMinutes(_eveningCheckIn, widget.settings.eveningOfficialStart);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل حضور اليوم'),
        actions: [
          IconButton(
            tooltip: 'حفظ السجل',
            icon: const Icon(Icons.check),
            onPressed: _saveRecord,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // شريط اختيار التاريخ
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.calendar_month, color: Colors.indigo),
              title: Text(dateFormat.format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(_isHoliday ? 'عطلة رسمية' : 'يوم عمل عادي'),
              trailing: OutlinedButton(
                onPressed: _pickDate,
                child: const Text('تغيير التاريخ'),
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (widget.supermarkets.isEmpty) ...[
            Card(
              color: Colors.amber.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'تنبيه: لم تقم بإضافة أي سوبر ماركت بعد. يرجى العودة للشاشة الرئيسية والضغط على أيقونة السوبر لإضافة أماكن دوامك أولاً.',
                        style: TextStyle(fontSize: 12, color: Colors.brown, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // خيار تحديد اليوم كعطلة
          Card(
            color: _isHoliday ? Colors.orange.shade50 : null,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('اعتبار هذا اليوم عطلة', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('إيقاف احتساب ساعات العمل والتأخير لهذا اليوم'),
                    secondary: Icon(Icons.beach_access, color: _isHoliday ? Colors.orange : Colors.grey),
                    value: _isHoliday,
                    onChanged: (val) {
                      setState(() {
                        _isHoliday = val;
                      });
                    },
                  ),
                  if (_isHoliday) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _holidayNoteController,
                      decoration: const InputDecoration(
                        labelText: 'سبب أو مسمى العطلة',
                        hintText: 'مثال: عطلة أسبوعية، إجازة مرضية، عطلة رسمية...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.notes),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // دوام الفترة الصباحية
          if (!_isHoliday) ...[
            _buildShiftCard(
              shiftTitle: 'الفترة الأولى (الصباحية)',
              icon: Icons.wb_sunny_outlined,
              color: Colors.amber.shade800,
              isEnabled: _hasMorningShift,
              onToggleEnabled: (val) => setState(() => _hasMorningShift = val),
              selectedSupermarketId: _morningSupermarketId,
              onSupermarketChanged: (val) => setState(() => _morningSupermarketId = val),
              checkIn: _morningCheckIn,
              checkOut: _morningCheckOut,
              onCheckInTap: () async {
                final t = await _selectTime(_morningCheckIn ?? widget.settings.morningOfficialStart);
                if (t != null) setState(() => _morningCheckIn = t);
              },
              onCheckOutTap: () async {
                final t = await _selectTime(_morningCheckOut ?? widget.settings.morningOfficialEnd);
                if (t != null) setState(() => _morningCheckOut = t);
              },
              workedHours: morningHours,
              delayMinutes: morningDelay,
              noteController: _morningNoteController,
            ),
            const SizedBox(height: 12),

            // دوام الفترة المسائية
            _buildShiftCard(
              shiftTitle: 'الفترة الثانية (المسائية)',
              icon: Icons.nightlight_round_outlined,
              color: Colors.indigo.shade700,
              isEnabled: _hasEveningShift,
              onToggleEnabled: (val) => setState(() => _hasEveningShift = val),
              selectedSupermarketId: _eveningSupermarketId,
              onSupermarketChanged: (val) => setState(() => _eveningSupermarketId = val),
              checkIn: _eveningCheckIn,
              checkOut: _eveningCheckOut,
              onCheckInTap: () async {
                final t = await _selectTime(_eveningCheckIn ?? widget.settings.eveningOfficialStart);
                if (t != null) setState(() => _eveningCheckIn = t);
              },
              onCheckOutTap: () async {
                final t = await _selectTime(_eveningCheckOut ?? widget.settings.eveningOfficialEnd);
                if (t != null) setState(() => _eveningCheckOut = t);
              },
              workedHours: eveningHours,
              delayMinutes: eveningDelay,
              noteController: _eveningNoteController,
            ),
            const SizedBox(height: 16),

            // شريط إجمالي اليوم
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text('مجموع ساعات اليوم', style: TextStyle(fontSize: 13, color: Colors.black87)),
                      const SizedBox(height: 4),
                      Text('${totalHours.toStringAsFixed(1)} ساعة',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)),
                    ],
                  ),
                  Column(
                    children: [
                      const Text('إجمالي تأخير اليوم', style: TextStyle(fontSize: 13, color: Colors.black87)),
                      const SizedBox(height: 4),
                      Text(
                        '${morningDelay + eveningDelay} دقيقة',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: (morningDelay + eveningDelay > 0) ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('حفظ حضور اليوم'),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _saveRecord,
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard({
    required String shiftTitle,
    required IconData icon,
    required Color color,
    required bool isEnabled,
    required ValueChanged<bool> onToggleEnabled,
    required String? selectedSupermarketId,
    required ValueChanged<String?> onSupermarketChanged,
    required TimeOfDay? checkIn,
    required TimeOfDay? checkOut,
    required VoidCallback onCheckInTap,
    required VoidCallback onCheckOutTap,
    required double workedHours,
    required int delayMinutes,
    required TextEditingController noteController,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shiftTitle,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
                Switch(
                  value: isEnabled,
                  onChanged: onToggleEnabled,
                ),
              ],
            ),
            if (isEnabled) ...[
              const Divider(),
              const SizedBox(height: 6),
              // اختيار السوبر ماركت
              DropdownButtonFormField<String>(
                value: selectedSupermarketId,
                decoration: const InputDecoration(
                  labelText: 'السوبر ماركت / مكان الدوام',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.storefront),
                ),
                items: widget.supermarkets.map((sm) {
                  return DropdownMenuItem(
                    value: sm.id,
                    child: Text(sm.name),
                  );
                }).toList(),
                onChanged: onSupermarketChanged,
              ),
              const SizedBox(height: 12),
              // أوقات الدخول والخروج
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.login, size: 18),
                      label: Text(checkIn != null ? 'دخول: ${checkIn.format(context)}' : 'وقت الدخول'),
                      onPressed: onCheckInTap,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout, size: 18),
                      label: Text(checkOut != null ? 'خروج: ${checkOut.format(context)}' : 'وقت الخروج'),
                      onPressed: onCheckOutTap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // إحصائيات الفترة السريعة
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ساعات الدوام: ${workedHours.toStringAsFixed(1)} ساعة',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    checkIn == null
                        ? 'حدد وقت الدخول'
                        : (delayMinutes > 0 ? 'تأخير: $delayMinutes دقيقة' : 'بدون تأخير ✓'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: checkIn == null
                          ? Colors.grey
                          : (delayMinutes > 0 ? Colors.red : Colors.green),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
