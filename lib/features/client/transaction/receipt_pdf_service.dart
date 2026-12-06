import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';

import 'package:bilSend/data/models/transaction_model.dart';
import 'package:bilSend/data/models/company_info.dart';
import 'package:bilSend/core/utils/currency_formatter.dart' as currency;

/// Generates and shares a PDF receipt for a completed transaction.
/// Extracted from the original guide/TransactionsScreen PDF logic — the
/// layout is unchanged, only relocated and made reusable.
class ReceiptPdfService {
  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _formatTime(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  static String _formatAmount(String amount) => currency.formatAmount(amount);

  static Future<void> generateAndShare(
    TransactionModel txn, {
    List<CompanyInfo>? companyInfo,
    bool forBeneficiary = false,
  }) async {
    String? contactFor(String type) {
      for (final info in companyInfo ?? const <CompanyInfo>[]) {
        if (info.type == type && info.content.trim().isNotEmpty) return info.content.trim();
      }
      return null;
    }

    final phone = contactFor('phone');
    final email = contactFor('email');
    final address = contactFor('address');
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        width: 55,
                        height: 55,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.teal,
                          borderRadius: pw.BorderRadius.circular(8),
                        ),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Bior Investment LTD',
                            style: pw.TextStyle(
                              fontSize: 22,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.teal,
                            ),
                          ),
                          pw.Text('OFFICIAL PAYMENT RECEIPT', style: pw.TextStyle(fontSize: 12)),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'Date: ${_formatDate(txn.confirmedAt)}  •  Time: ${_formatTime(txn.confirmedAt)}',
                            style: pw.TextStyle(fontSize: 10),
                          ),
                          pw.Text(
                            'Reference: ${txn.transactionReference}',
                            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 16),
                  pw.Divider(),
                  pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey300),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(2),
                      1: const pw.FlexColumnWidth(3),
                    },
                    children: [
                      if (forBeneficiary)
                        _tableRow('Amount Received', '${_formatAmount(txn.netAmount)} ${txn.currency}', true)
                      else ...[
                        _tableRow('Transfer Amount', '${_formatAmount(txn.amount)} ${txn.currency}', true),
                        _tableRow('Transaction Fee', '${_formatAmount(txn.chargeAmount)} ${txn.currency}'),
                        _tableRow('Net Amount', '${_formatAmount(txn.netAmount)} ${txn.currency}', true),
                      ],
                      _tableRow('Sender (FROM)', txn.senderName),
                      _tableRow('Receiver (TO)', '${txn.receiverName}\n${txn.receiverContact ?? ''}'),
                      _tableRow('Status', 'COMPLETED', false, PdfColors.green),
                      _tableRow('Date', _formatDate(txn.confirmedAt)),
                      _tableRow('Time', _formatTime(txn.confirmedAt)),
                    ],
                  ),
                  pw.SizedBox(height: 20),
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: 'Ref:${txn.transactionReference}|'
                              'Amt:${forBeneficiary ? txn.netAmount : txn.amount}|Curr:${txn.currency}',
                          width: 100,
                          height: 100,
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'SCAN TO VERIFY',
                          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.teal),
                        ),
                      ],
                    ),
                  ),
                  pw.Spacer(),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _signatureBlock('Authorized Signature'),
                      _signatureBlock('Customer Signature'),
                    ],
                  ),
                  pw.SizedBox(height: 20),
                  pw.Divider(),
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Thank you for choosing Bior Investment LTD',
                          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'This receipt serves as an official confirmation of your transaction.',
                          style: pw.TextStyle(fontSize: 10),
                          textAlign: pw.TextAlign.center,
                        ),
                        pw.SizedBox(height: 2),
                        if (phone != null || email != null || address != null)
                          pw.Text(
                            [
                              if (phone != null) 'Tel: $phone',
                              if (email != null) 'Email: $email',
                              if (address != null) address,
                            ].join('   •   '),
                            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                            textAlign: pw.TextAlign.center,
                          )
                        else
                          pw.Text(
                            'For support, contact us via our official channels.',
                            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      await _sharePdfFile(pdfBytes, 'receipt_${txn.transactionReference}.pdf');
    } catch (e) {
      Get.snackbar('Error', 'Failed to generate receipt PDF: $e',
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  static Future<void> _sharePdfFile(Uint8List pdfBytes, String filename) async {
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await Printing.sharePdf(bytes: pdfBytes, filename: filename);
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(pdfBytes);
        Get.snackbar('Info', 'PDF saved to ${file.path}',
            backgroundColor: Colors.green, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to share PDF: $e',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  static pw.TableRow _tableRow(String label, String value, [bool highlight = false, PdfColor? valueColor]) {
    return pw.TableRow(
      decoration: highlight ? pw.BoxDecoration(color: PdfColors.teal100) : null,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(label, style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: highlight ? 14 : 11,
              fontWeight: highlight ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: valueColor ?? PdfColors.black,
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _signatureBlock(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 160,
          height: 40,
          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black))),
        ),
        pw.SizedBox(height: 4),
        pw.Text(title, style: pw.TextStyle(fontSize: 10)),
      ],
    );
  }
}
