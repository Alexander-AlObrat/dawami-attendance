import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/supermarket.dart';
import 'analytics_engine.dart';

class PdfReportService {
  static Future<Uint8List> generateAttendanceReport({
    required AttendanceSummary summary,
    required AppSettings settings,
    required List<Supermarket> supermarkets,
    String? filterSupermarketName,
  }) async {
    final pdf = pw.Document();

    // Load bundled offline Arabic TTF fonts
    final regularData = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
    final arabicFont = pw.Font.ttf(regularData);
    final arabicBold = pw.Font.ttf(boldData);

    // Load app icon image for the PDF header
    pw.MemoryImage? logoImage;
    try {
      final iconBytes = await rootBundle.load('assets/icon/app_icon.png');
      logoImage = pw.MemoryImage(iconBytes.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }

    final dateFormat = DateFormat('yyyy/MM/dd', 'en');
    final dayNameFormat = DateFormat('EEEE', 'ar');

    final smMap = {for (var sm in supermarkets) sm.id: sm.name};

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(
          base: arabicFont,
          bold: arabicBold,
          fontFallback: [arabicFont],
        ),
        header: (context) => _buildPdfHeader(
          context,
          summary: summary,
          logoImage: logoImage,
          filterSupermarketName: filterSupermarketName,
          dateFormat: dateFormat,
        ),
        footer: (context) => _buildPdfFooter(context),
        build: (context) => [
          pw.SizedBox(height: 10),

          // Personal Profile Card (if filled)
          if (settings.hasProfileInfo) ...[
            _buildProfileSection(settings),
            pw.SizedBox(height: 12),
          ],

          // Analytics Summary Cards
          _buildKpiSection(summary),
          pw.SizedBox(height: 16),

          // Supermarkets Breakdown Table (if multiple)
          if (filterSupermarketName == null && summary.supermarketStats.isNotEmpty) ...[
            pw.Text(
              'توزيع ساعات الدوام حسب السوبر / الفرع:',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900),
            ),
            pw.SizedBox(height: 6),
            _buildSupermarketTable(summary.supermarketStats),
            pw.SizedBox(height: 16),
          ],

          // Detailed Daily Attendance Statement Table
          pw.Text(
            'الكشف اليومي المفصل للحركات وساعات الدوام:',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900),
          ),
          pw.SizedBox(height: 6),
          _buildDailyTable(
            summary: summary,
            settings: settings,
            smMap: smMap,
            dateFormat: dateFormat,
            dayNameFormat: dayNameFormat,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildPdfHeader(
    pw.Context context, {
    required AttendanceSummary summary,
    required pw.MemoryImage? logoImage,
    required String? filterSupermarketName,
    required DateFormat dateFormat,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.blueGrey200, width: 1.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoImage != null) ...[
                pw.ClipRRect(
                  horizontalRadius: 6,
                  verticalRadius: 6,
                  child: pw.Image(logoImage, width: 42, height: 42),
                ),
                pw.SizedBox(width: 10),
              ],
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'تقرير الحضور وساعات الدوام',
                    style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                  ),
                  pw.Text(
                    'الفترة من: ${dateFormat.format(summary.fromDate)}  إلى: ${dateFormat.format(summary.toDate)}',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                  ),
                  if (filterSupermarketName != null)
                    pw.Text(
                      'الفرع: $filterSupermarketName',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800),
                    ),
                ],
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'تاريخ التصدير: ${dateFormat.format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
              ),
              pw.Text(
                AppConfig.isDemoMode ? 'الحالة: نسخة تجريبية (Demo)' : 'الحالة: كشف رسمي معتمد',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: AppConfig.isDemoMode ? PdfColors.orange800 : PdfColors.green800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildProfileSection(AppSettings settings) {
    final items = <MapEntry<String, String>>[];
    if (settings.fullName.trim().isNotEmpty) items.add(MapEntry('الاسم', settings.fullName.trim()));
    if (settings.jobTitle.trim().isNotEmpty) items.add(MapEntry('المسمى الوظيفي', settings.jobTitle.trim()));
    if (settings.employeeId.trim().isNotEmpty) items.add(MapEntry('الرقم الوظيفي', settings.employeeId.trim()));
    if (settings.phone.trim().isNotEmpty) items.add(MapEntry('رقم الهاتف', settings.phone.trim()));
    if (settings.companyName.trim().isNotEmpty) items.add(MapEntry('الجهة / الشركة', settings.companyName.trim()));

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'بيانات الموظف / صاحب الكشف',
            style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
          ),
          pw.SizedBox(height: 5),
          pw.Wrap(
            spacing: 18,
            runSpacing: 4,
            children: items.map((e) {
              return pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text('${e.key}: ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                  pw.Text(e.value, style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildKpiSection(AttendanceSummary summary) {
    return pw.Row(
      children: [
        _buildKpiBox(
          title: 'معدل الحضور',
          value: '${summary.attendanceRateHours.toStringAsFixed(1)}%',
          subtitle: '${summary.attendedDays} حضور | ${summary.absentDays} غياب (${summary.elapsedWorkDays} يوم)',
          color: PdfColors.green800,
          bgColor: PdfColors.green50,
        ),
        pw.SizedBox(width: 8),
        _buildKpiBox(
          title: 'ساعات العمل الفعلية',
          value: '${summary.totalWorkedHours.toStringAsFixed(1)} س',
          subtitle: 'المطلوب: ${summary.totalExpectedHours.toStringAsFixed(1)} س',
          color: PdfColors.blue800,
          bgColor: PdfColors.blue50,
        ),
        pw.SizedBox(width: 8),
        _buildKpiBox(
          title: 'إجمالي التأخير',
          value: summary.delayFormatted,
          subtitle: 'مجموع الفترتين',
          color: summary.totalDelayMinutes > 0 ? PdfColors.red800 : PdfColors.teal800,
          bgColor: summary.totalDelayMinutes > 0 ? PdfColors.red50 : PdfColors.teal50,
        ),
        pw.SizedBox(width: 8),
        _buildKpiBox(
          title: 'أيام العطل',
          value: '${summary.holidayDays} يوم',
          subtitle: 'أسبوعية ومناسبات',
          color: PdfColors.orange900,
          bgColor: PdfColors.orange50,
        ),
      ],
    );
  }

  static pw.Widget _buildKpiBox({
    required String title,
    required String value,
    required String subtitle,
    required PdfColor color,
    required PdfColor bgColor,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: pw.BoxDecoration(
          color: bgColor,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: color, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(title, style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800)),
            pw.SizedBox(height: 3),
            pw.Text(value, style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold, color: color)),
            pw.SizedBox(height: 2),
            pw.Text(subtitle, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildSupermarketTable(List<SupermarketStat> stats) {
    return pw.TableHelper.fromTextArray(
      headers: ['التأخير', 'ساعات الدوام', 'عدد الفترات', 'الموقع', 'السوبر ماركت / مكان العمل'],
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8.5),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo800),
      cellAlignment: pw.Alignment.center,
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellHeight: 22,
      data: stats.map((s) {
        return [
          '${s.delayMinutes} دقيقة',
          '${s.workedHours.toStringAsFixed(1)} ساعة',
          '${s.shiftCount} فترة',
          s.supermarket.location.isEmpty ? '-' : s.supermarket.location,
          s.supermarket.name,
        ];
      }).toList(),
    );
  }

  static pw.Widget _buildDailyTable({
    required AttendanceSummary summary,
    required AppSettings settings,
    required Map<String, String> smMap,
    required DateFormat dateFormat,
    required DateFormat dayNameFormat,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return pw.TableHelper.fromTextArray(
      headers: ['مجموع اليوم', 'الفترة الثانية (المسائية)', 'الفترة الأولى (الصباحية)', 'الحالة', 'التاريخ واليوم'],
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8.5),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
      cellAlignment: pw.Alignment.center,
      cellStyle: const pw.TextStyle(fontSize: 7.5),
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      data: summary.periodRecords.map((r) {
        final dateStr = '${dayNameFormat.format(r.date)} ${dateFormat.format(r.date)}';

        if (r.isHolidayOverride || settings.isHoliday(r.date)) {
          final note = r.holidayNote ?? (settings.isWeeklyHoliday(r.date) ? 'عطلة أسبوعية' : 'عطلة رسمية');
          return [
            '0.0 س',
            '-',
            '-',
            note,
            dateStr,
          ];
        }

        final mText = _formatShiftText(r.morningShift, smMap, settings.morningOfficialStart);
        final eText = _formatShiftText(r.eveningShift, smMap, settings.eveningOfficialStart);

        final isFuture = r.date.isAfter(today);
        final status = r.hasAnyAttendance ? 'حضور' : (isFuture ? 'قادم' : 'غياب');
        final totalText = (!r.hasAnyAttendance && isFuture) ? '-' : '${r.totalWorkedHours.toStringAsFixed(1)} س';

        return [
          totalText,
          eText,
          mText,
          status,
          dateStr,
        ];
      }).toList(),
    );
  }

  static String _formatShiftText(
    dynamic shift,
    Map<String, String> smMap,
    dynamic officialStart,
  ) {
    if (shift == null || shift.workedHours == 0.0) return 'لا يوجد دوام';
    final smName = smMap[shift.supermarketId] ?? 'فرع';
    final inTime = shift.actualCheckIn != null
        ? '${shift.actualCheckIn!.hour.toString().padLeft(2, '0')}:${shift.actualCheckIn!.minute.toString().padLeft(2, '0')}'
        : '--:--';
    final outTime = shift.actualCheckOut != null
        ? '${shift.actualCheckOut!.hour.toString().padLeft(2, '0')}:${shift.actualCheckOut!.minute.toString().padLeft(2, '0')}'
        : '--:--';

    final delay = shift.calculateDelayMinutes(officialStart);
    final delayStr = delay > 0 ? ' (تأخير $delay د)' : '';

    return '$smName: $inTime - $outTime (${shift.workedHours.toStringAsFixed(1)}س)$delayStr';
  }

  static pw.Widget _buildPdfFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('تم التصدير بواسطة تطبيق نظام الحضور والدوام', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          pw.Text('صفحة ${context.pageNumber} من ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        ],
      ),
    );
  }
}
