import 'dart:io';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'reminderModel.dart';

/// Service for exporting adherence data to various formats
class ExportService {
  /// Export adherence logs to CSV format
  Future<String> exportToCSV(List<AdherenceLog> logs) async {
    final buffer = StringBuffer();

    // Header
    buffer.writeln('Date,Time,Medication,Status,Skip Reason,Notes');

    // Data rows
    for (var log in logs) {
      final date = DateFormat('yyyy-MM-dd').format(log.scheduledTime);
      final time = DateFormat('HH:mm').format(log.scheduledTime);
      final skipReason = log.skipReason ?? '';
      final notes = log.notes ?? '';

      buffer.writeln('$date,$time,"${log.reminderName}",${log.status},"$skipReason","$notes"');
    }

    return buffer.toString();
  }

  /// Export adherence logs to Excel format
  Future<File> exportToExcel(List<AdherenceLog> logs, String fileName) async {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');
    final sheet = excel['Adherence History'];

    // Headers
    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Time'),
      TextCellValue('Medication'),
      TextCellValue('Status'),
      TextCellValue('Skip Reason'),
      TextCellValue('Notes'),
      TextCellValue('Scheduled Time'),
      TextCellValue('Actual Time'),
    ]);

    // Data rows
    for (var log in logs) {
      sheet.appendRow([
        TextCellValue(DateFormat('yyyy-MM-dd').format(log.scheduledTime)),
        TextCellValue(DateFormat('HH:mm').format(log.scheduledTime)),
        TextCellValue(log.reminderName),
        TextCellValue(log.status),
        TextCellValue(log.skipReason ?? ''),
        TextCellValue(log.notes ?? ''),
        TextCellValue(DateFormat('yyyy-MM-dd HH:mm').format(log.scheduledTime)),
        TextCellValue(
          log.actualTime != null
              ? DateFormat('yyyy-MM-dd HH:mm').format(log.actualTime!)
              : '',
        ),
      ]);
    }

    // Save file
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/$fileName.xlsx';
    final file = File(filePath);
    await file.writeAsBytes(excel.encode()!);

    return file;
  }

  /// Export adherence logs to PDF format
  Future<File> exportToPDF(List<AdherenceLog> logs, String fileName) async {
    final pdf = pw.Document();

    // Calculate statistics
    final total = logs.length;
    final taken = logs.where((l) => l.status == 'Taken').length;
    final skipped = logs.where((l) => l.status == 'Skipped').length;
    final missed = logs.where((l) => l.status == 'Missed').length;
    final adherenceRate = total > 0 ? (taken / total * 100).toStringAsFixed(1) : '0.0';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return [
            // Header
            pw.Header(
              level: 0,
              child: pw.Text(
                'Medication Adherence Report',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 20),

            // Statistics
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Summary Statistics',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatBox('Total Doses', total.toString()),
                      _buildStatBox('Taken', taken.toString()),
                      _buildStatBox('Skipped', skipped.toString()),
                      _buildStatBox('Missed', missed.toString()),
                      _buildStatBox('Adherence Rate', '$adherenceRate%'),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Table
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                // Header row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _buildTableCell('Date', isHeader: true),
                    _buildTableCell('Time', isHeader: true),
                    _buildTableCell('Medication', isHeader: true),
                    _buildTableCell('Status', isHeader: true),
                    _buildTableCell('Skip Reason', isHeader: true),
                  ],
                ),
                // Data rows
                ...logs.map((log) => pw.TableRow(
                  children: [
                    _buildTableCell(DateFormat('yyyy-MM-dd').format(log.scheduledTime)),
                    _buildTableCell(DateFormat('HH:mm').format(log.scheduledTime)),
                    _buildTableCell(log.reminderName),
                    _buildTableCell(log.status),
                    _buildTableCell(log.skipReason ?? ''),
                  ],
                )),
              ],
            ),

            // Footer
            pw.SizedBox(height: 20),
            pw.Text(
              'Generated on: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ];
        },
      ),
    );

    // Save file
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/$fileName.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  pw.Widget _buildStatBox(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 12 : 10,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Share/print PDF
  Future<void> printPDF(File pdfFile) async {
    final bytes = await pdfFile.readAsBytes();
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
    );
  }
}

