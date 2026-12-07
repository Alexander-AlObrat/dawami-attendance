import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../models/app_settings.dart';
import '../models/supermarket.dart';
import '../services/analytics_engine.dart';
import '../services/pdf_report_service.dart';

class PdfPreviewScreen extends StatelessWidget {
  final AttendanceSummary summary;
  final AppSettings settings;
  final List<Supermarket> supermarkets;
  final String? filterSupermarketName;

  const PdfPreviewScreen({
    super.key,
    required this.summary,
    required this.settings,
    required this.supermarkets,
    this.filterSupermarketName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('معاينة وطباعة تقرير الدوام'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'مشاركة التقرير',
            onPressed: () async {
              final bytes = await PdfReportService.generateAttendanceReport(
                summary: summary,
                settings: settings,
                supermarkets: supermarkets,
                filterSupermarketName: filterSupermarketName,
              );
              await Printing.sharePdf(
                bytes: bytes,
                filename: 'attendance_report_${DateTime.now().millisecondsSinceEpoch}.pdf',
              );
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => PdfReportService.generateAttendanceReport(
          summary: summary,
          settings: settings,
          supermarkets: supermarkets,
          filterSupermarketName: filterSupermarketName,
        ),
        canChangeOrientation: false,
        canChangePageFormat: false,
        initialPageFormat: PdfPageFormat.a4,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: 'تقرير_الحضور_والدوام.pdf',
        previewPageMargin: const EdgeInsets.all(12),
      ),
    );
  }
}
