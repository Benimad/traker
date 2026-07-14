import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:share_plus/share_plus.dart';

/// Generates and shares PDF / CSV reports. All processing happens on device.
class ExportService {
  ExportService._();

  static final ExportService instance = ExportService._();

  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

  String _categoryName(String id, Map<String, CategoryModel> categories) =>
      categories[id]?.name ?? 'Other';

  // ---------------------------------------------------------------- CSV

  /// Builds a CSV string of [transactions] (RFC 4180 style quoting).
  String buildCsv(
    List<TransactionModel> transactions,
    Map<String, CategoryModel> categories,
  ) {
    String escape(String v) => '"${v.replaceAll('"', '""')}"';
    final buffer = StringBuffer(
        'Date,Title,Type,Category,Amount,Payment Method,Notes\r\n');
    for (final t in transactions) {
      buffer.write([
        escape(_dateFormat.format(t.date)),
        escape(t.title),
        escape(t.isIncome ? 'Income' : 'Expense'),
        escape(_categoryName(t.categoryId, categories)),
        t.amount.toStringAsFixed(2),
        escape(t.paymentMethod),
        escape(t.note),
      ].join(','));
      buffer.write('\r\n');
    }
    return buffer.toString();
  }

  /// Writes the CSV to a temp file and opens the system share sheet.
  Future<void> shareCsv(
    List<TransactionModel> transactions,
    Map<String, CategoryModel> categories,
  ) async {
    final csv = buildCsv(transactions, categories);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path,
        'pocketflow_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv'));
    await file.writeAsString(csv);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      subject: 'PocketFlow transactions export',
    ));
  }

  // ---------------------------------------------------------------- PDF

  /// Builds a summary + transactions PDF report.
  Future<Uint8List> buildPdf({
    required String periodLabel,
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categories,
    required String currencyCode,
  }) async {
    final income = transactions
        .where((t) => t.isIncome)
        .fold<double>(0, (s, t) => s + t.amount);
    final expense = transactions
        .where((t) => t.isExpense)
        .fold<double>(0, (s, t) => s + t.amount);

    // Expense totals per category, largest first.
    final byCategory = <String, double>{};
    for (final t in transactions.where((t) => t.isExpense)) {
      byCategory.update(t.categoryId, (v) => v + t.amount,
          ifAbsent: () => t.amount);
    }
    final categoryRows = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    String money(double v) => CurrencyFormatter.format(v, currencyCode);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('PocketFlow Report',
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text(periodLabel,
                    style: const pw.TextStyle(
                        fontSize: 12, color: PdfColors.grey700)),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              _summaryCell('Income', money(income), PdfColors.green),
              pw.SizedBox(width: 12),
              _summaryCell('Expenses', money(expense), PdfColors.red),
              pw.SizedBox(width: 12),
              _summaryCell('Balance', money(income - expense),
                  PdfColors.blue),
            ],
          ),
          pw.SizedBox(height: 20),
          if (categoryRows.isNotEmpty) ...[
            pw.Text('Spending by category',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Category', 'Amount', 'Share'],
              data: [
                for (final row in categoryRows)
                  [
                    _categoryName(row.key, categories),
                    money(row.value),
                    expense == 0
                        ? '0%'
                        : '${(row.value / expense * 100).toStringAsFixed(1)}%',
                  ],
              ],
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.indigo),
              cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 8, vertical: 4),
            ),
            pw.SizedBox(height: 20),
          ],
          pw.Text('Transactions (${transactions.length})',
              style:
                  pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],
            data: [
              for (final t in transactions)
                [
                  DateFormat('dd/MM/yy').format(t.date),
                  t.title,
                  _categoryName(t.categoryId, categories),
                  t.isIncome ? 'Income' : 'Expense',
                  money(t.amount),
                ],
            ],
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColors.indigo),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _summaryCell(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(
                    fontSize: 10, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }

  /// Builds the PDF and opens the platform share dialog.
  Future<void> sharePdf({
    required String periodLabel,
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categories,
    required String currencyCode,
  }) async {
    final bytes = await buildPdf(
      periodLabel: periodLabel,
      transactions: transactions,
      categories: categories,
      currencyCode: currencyCode,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename:
          'pocketflow_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf',
    );
  }
}
