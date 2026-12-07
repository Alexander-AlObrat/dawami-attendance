import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/app_settings.dart';
import '../models/daily_record.dart';
import '../models/supermarket.dart';
import '../services/analytics_engine.dart';
import '../services/storage_service.dart';
import '../widgets/analytics_charts.dart';
import '../widgets/skeleton_loader.dart';
import 'attendance_entry_screen.dart';
import 'pdf_preview_screen.dart';

class DashboardScreen extends StatefulWidget {
  final StorageService storageService;
  final VoidCallback? onRequestAddSupermarket;

  const DashboardScreen({
    super.key,
    required this.storageService,
    this.onRequestAddSupermarket,
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  late AppSettings _settings;
  late List<Supermarket> _supermarkets;
  late Map<String, DailyRecord> _records;

  late DateTime _fromDate;
  late DateTime _toDate;
  String? _selectedSupermarketId;
  bool _isLoading = true;
  String _activePreset = 'current_month';

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
    _settings = widget.storageService.loadSettings();
    _supermarkets = widget.storageService.loadSupermarkets();
    _records = widget.storageService.loadRecords();
    _initDateRange();

    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void reloadData() {
    setState(() {
      _settings = widget.storageService.loadSettings();
      _supermarkets = widget.storageService.loadSupermarkets();
      _records = widget.storageService.loadRecords();
      if (_selectedSupermarketId != null &&
          !_supermarkets.any((s) => s.id == _selectedSupermarketId)) {
        _selectedSupermarketId = null;
      }
    });
  }

  Future<void> _refreshWithSkeleton() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) {
      reloadData();
      setState(() => _isLoading = false);
    }
  }

  void _initDateRange() {
    final now = DateTime.now();
    final startDay = _settings.monthStartDay;
    final endDay = _settings.monthEndDay;

    if (startDay <= endDay) {
      _fromDate = DateTime(now.year, now.month, startDay);
      final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
      final safeEnd = endDay <= lastDayOfMonth ? endDay : lastDayOfMonth;
      _toDate = DateTime(now.year, now.month, safeEnd);
    } else {
      if (now.day >= startDay) {
        _fromDate = DateTime(now.year, now.month, startDay);
        _toDate = DateTime(now.year, now.month + 1, endDay);
      } else {
        _fromDate = DateTime(now.year, now.month - 1, startDay);
        _toDate = DateTime(now.year, now.month, endDay);
      }
    }
  }

  void _setPresetRange(String preset) {
    final now = DateTime.now();
    setState(() {
      _activePreset = preset;
      if (preset == 'current_month') {
        _initDateRange();
      } else if (preset == 'last_month') {
        final prev = DateTime(now.year, now.month - 1, 1);
        _fromDate = DateTime(prev.year, prev.month, 1);
        _toDate = DateTime(prev.year, prev.month + 1, 0);
      } else if (preset == 'last_30_days') {
        _toDate = now;
        _fromDate = now.subtract(const Duration(days: 29));
      }
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
    );
    if (picked != null) {
      setState(() {
        _activePreset = 'custom';
        _fromDate = picked.start;
        _toDate = picked.end;
      });
    }
  }

  void _openAttendanceEntry([DateTime? targetDate]) {
    final date = targetDate ?? DateTime.now();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AttendanceEntryScreen(
          initialDate: date,
          storageService: widget.storageService,
          settings: _settings,
          supermarkets: _supermarkets,
          onSaved: reloadData,
        ),
      ),
    );
  }

  void _openPdfPreview(AttendanceSummary summary) {
    final selectedSm = _selectedSupermarketId != null
        ? _supermarkets.firstWhere(
            (s) => s.id == _selectedSupermarketId,
            orElse: () => Supermarket(id: '', name: ''),
          )
        : null;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PdfPreviewScreen(
          summary: summary,
          settings: _settings,
          supermarkets: _supermarkets,
          filterSupermarketName: selectedSm?.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('yyyy/MM/dd', 'ar');

    final summary = _isLoading
        ? null
        : AnalyticsEngine.calculate(
            fromDate: _fromDate,
            toDate: _toDate,
            records: _records,
            settings: _settings,
            supermarkets: _supermarkets,
            filterSupermarketId: _selectedSupermarketId,
          );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 30,
                height: 30,
                errorBuilder: (_, _, _) => const Icon(Icons.access_time),
              ),
            ),
            const SizedBox(width: 10),
            const Text('نظام الحضور والدوام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          if (summary != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_rounded),
              tooltip: 'تصدير وطباعة PDF',
              onPressed: () => _openPdfPreview(summary),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('تسجيل دوام اليوم'),
        onPressed: () => _openAttendanceEntry(),
      ),
      body: _isLoading
          ? const DashboardSkeletonLoader()
          : RefreshIndicator(
              onRefresh: _refreshWithSkeleton,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_supermarkets.isEmpty) ...[
                    _buildEmptySupermarketBanner(theme),
                    const SizedBox(height: 12),
                  ],

                  _buildFilterCard(theme, dateFormat),
                  const SizedBox(height: 16),

                  if (!summary!.hasAnyData) ...[
                    _buildNoDataBanner(theme),
                    const SizedBox(height: 12),
                  ],

                  _buildAnalyticsKpiGrid(theme, summary),
                  const SizedBox(height: 16),

                  AnalyticsChartsSection(summary: summary, settings: _settings),
                  const SizedBox(height: 16),

                  if (_selectedSupermarketId == null && summary.supermarketStats.isNotEmpty) ...[
                    _buildSupermarketAnalyticsSection(theme, summary),
                    const SizedBox(height: 16),
                  ],

                  FilledButton.icon(
                    icon: const Icon(Icons.print_rounded),
                    label: const Text(
                      'معاينة وطباعة التقرير التحليلي (PDF)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _openPdfPreview(summary),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'كشف الأيام المفصل (${summary.periodRecords.length} يوم)',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'اضغط على اليوم للتعديل',
                        style: TextStyle(fontSize: 12, color: theme.hintColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  _buildDailyRecordsList(theme, summary),
                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptySupermarketBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.storefront_rounded, color: theme.colorScheme.primary, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الخطوة الأولى: إضافة السوبرات',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 3),
                Text(
                  'أضف أسماء السوبرات التي تداوم بها لتتمكن من تسجيل حضورك.',
                  style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                ),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: widget.onRequestAddSupermarket,
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: theme.hintColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'لا توجد سجلات حضور مدخلة في هذه الفترة حتى الآن. التحليلات أدناه تعكس بياناتك الفعلية فقط.',
              style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard(ThemeData theme, DateFormat dateFormat) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('فترة التحليل:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range_rounded, size: 16),
                  label: Text('${dateFormat.format(_fromDate)} - ${dateFormat.format(_toDate)}',
                      style: const TextStyle(fontSize: 12)),
                  onPressed: _pickDateRange,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('هذا الشهر'),
                    selected: _activePreset == 'current_month',
                    onSelected: (_) => _setPresetRange('current_month'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('الشهر الماضي'),
                    selected: _activePreset == 'last_month',
                    onSelected: (_) => _setPresetRange('last_month'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('آخر 30 يوم'),
                    selected: _activePreset == 'last_30_days',
                    onSelected: (_) => _setPresetRange('last_30_days'),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            DropdownButtonFormField<String?>(
              value: _selectedSupermarketId,
              decoration: const InputDecoration(
                labelText: 'تصفية حسب السوبر ماركت',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.store_rounded),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('كافة السوبرات (إجمالي شامل)')),
                ..._supermarkets.map(
                  (sm) => DropdownMenuItem(value: sm.id, child: Text(sm.name)),
                ),
              ],
              onChanged: (val) => setState(() => _selectedSupermarketId = val),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsKpiGrid(ThemeData theme, AttendanceSummary summary) {
    final isDark = theme.brightness == Brightness.dark;
    final green = isDark ? Colors.greenAccent.shade400 : Colors.green.shade700;
    final blue = isDark ? Colors.lightBlueAccent.shade200 : Colors.blue.shade700;
    final delayColor = summary.totalDelayMinutes > 0
        ? (isDark ? Colors.redAccent.shade200 : Colors.red.shade700)
        : (isDark ? Colors.tealAccent.shade200 : Colors.teal.shade700);
    final orange = isDark ? Colors.orangeAccent.shade200 : Colors.orange.shade800;

    return Column(
      children: [
        Row(
          children: [
            _buildMetricCard(
              theme: theme,
              title: 'معدل الحضور',
              value: '${summary.attendanceRateHours.toStringAsFixed(1)}%',
              subtitle: summary.elapsedWorkDays > 0
                  ? '${summary.attendedDays} حضور | ${summary.absentDays} غياب'
                  : 'لا توجد أيام منقضية',
              icon: Icons.pie_chart_rounded,
              color: green,
              progress: summary.attendanceRateHours / 100.0,
            ),
            const SizedBox(width: 10),
            _buildMetricCard(
              theme: theme,
              title: 'ساعات العمل الفعلية',
              value: '${summary.totalWorkedHours.toStringAsFixed(1)} س',
              subtitle: 'المطلوب: ${summary.totalExpectedHours.toStringAsFixed(1)} س',
              icon: Icons.timer_rounded,
              color: blue,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildMetricCard(
              theme: theme,
              title: 'إجمالي التأخير',
              value: summary.delayFormatted,
              subtitle: 'عن المواعيد الرسمية',
              icon: Icons.alarm_off_rounded,
              color: delayColor,
            ),
            const SizedBox(width: 10),
            _buildMetricCard(
              theme: theme,
              title: 'أيام العطل',
              value: '${summary.holidayDays} يوم',
              subtitle: 'أسبوعية ورسمية',
              icon: Icons.beach_access_rounded,
              color: orange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required ThemeData theme,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    double? progress,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color),
                ),
                Icon(icon, color: color, size: 22),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            if (progress != null) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 10.5, color: theme.hintColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildSupermarketAnalyticsSection(ThemeData theme, AttendanceSummary summary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'توزيع ساعات الدوام حسب السوبر ماركت',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 10),
            ...summary.supermarketStats.map((st) {
              final pct = summary.totalWorkedHours > 0
                  ? (st.workedHours / summary.totalWorkedHours).clamp(0.0, 1.0)
                  : 0.0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(st.supermarket.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('${st.workedHours.toStringAsFixed(1)} ساعة (${(pct * 100).toStringAsFixed(0)}%)'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: pct,
                      color: Color(st.supermarket.colorValue),
                      backgroundColor: theme.dividerColor.withValues(alpha: 0.25),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${st.shiftCount} فترات | تأخير: ${st.delayMinutes} دقيقة',
                      style: TextStyle(fontSize: 11, color: theme.hintColor),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyRecordsList(ThemeData theme, AttendanceSummary summary) {
    final dateFormat = DateFormat('yyyy/MM/dd', 'ar');
    final dayFormat = DateFormat('EEEE', 'ar');
    final smMap = {for (var sm in _supermarkets) sm.id: sm};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final sortedRecords = List<DailyRecord>.from(summary.periodRecords.reversed);

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sortedRecords.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final r = sortedRecords[index];
        final isHol = r.isHolidayOverride || _settings.isHoliday(r.date);
        final isFuture = r.date.isAfter(today);

        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openAttendanceEntry(r.date),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 88,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dayFormat.format(r.date),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isHol
                                ? Colors.orange
                                : theme.colorScheme.primary,
                          ),
                        ),
                        Text(dateFormat.format(r.date), style: TextStyle(fontSize: 10.5, color: theme.hintColor)),
                      ],
                    ),
                  ),
                  const VerticalDivider(),
                  Expanded(
                    child: isHol
                        ? Row(
                            children: [
                              const Icon(Icons.beach_access_rounded, size: 17, color: Colors.orange),
                              const SizedBox(width: 6),
                              Text(
                                r.holidayNote ?? (_settings.isWeeklyHoliday(r.date) ? 'عطلة أسبوعية' : 'عطلة رسمية'),
                                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.orange, fontSize: 12.5),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (r.morningShift != null && r.morningShift!.workedHours > 0)
                                _buildShiftRow(
                                  theme: theme,
                                  label: 'صباحاً',
                                  sm: smMap[r.morningShift!.supermarketId],
                                  shift: r.morningShift!,
                                  officialStart: _settings.morningOfficialStart,
                                ),
                              if (r.eveningShift != null && r.eveningShift!.workedHours > 0)
                                _buildShiftRow(
                                  theme: theme,
                                  label: 'مساءً',
                                  sm: smMap[r.eveningShift!.supermarketId],
                                  shift: r.eveningShift!,
                                  officialStart: _settings.eveningOfficialStart,
                                ),
                              if (!r.hasAnyAttendance)
                                Text(
                                  isFuture ? 'قادم (لم يحن بعد)' : 'لم يتم تسجيل دوام (غياب)',
                                  style: TextStyle(
                                    color: isFuture ? theme.hintColor : Colors.red.shade400,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        (isHol || (!r.hasAnyAttendance && isFuture))
                            ? '-'
                            : '${r.totalWorkedHours.toStringAsFixed(1)} س',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: (isHol || isFuture)
                              ? theme.hintColor
                              : (r.totalWorkedHours > 0 ? theme.colorScheme.primary : Colors.red.shade400),
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, size: 18, color: theme.hintColor),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShiftRow({
    required ThemeData theme,
    required String label,
    required Supermarket? sm,
    required dynamic shift,
    required TimeOfDay officialStart,
  }) {
    final delay = shift.calculateDelayMinutes(officialStart);
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${sm?.name ?? "فرع"}: ${shift.workedHours.toStringAsFixed(1)}س',
              style: const TextStyle(fontSize: 11.5),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (delay > 0)
            Text(' (تأخير $delay د)', style: TextStyle(fontSize: 10, color: Colors.red.shade400)),
        ],
      ),
    );
  }
}
