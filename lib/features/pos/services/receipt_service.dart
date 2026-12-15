import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/apparel_constants.dart';
import '../models/pos_models.dart';

class ReceiptService {
  ReceiptService._();

  static Future<Uint8List> build80mmPdf(ReceiptData receipt) async {
    final doc = pw.Document();
    final pageFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              receipt.storeName.toUpperCase(),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              receipt.storeAddress,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 8),
            ),
            if (receipt.storePhone.isNotEmpty)
              pw.Text(
                receipt.storePhone,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            if (receipt.taxNumber.isNotEmpty)
              pw.Text(
                'NTN/STRN: ${receipt.taxNumber}',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7),
              ),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            _metaRow('Receipt:', receipt.receiptNumber),
            _metaRow(
              'Date:',
              DateFormat('dd MMM yyyy, hh:mm a').format(receipt.date),
            ),
            _metaRow('Cashier:', receipt.cashierName),
            _metaRow('Customer:', receipt.customerName),
            if (receipt.customerPhone.isNotEmpty)
              _metaRow('Phone:', receipt.customerPhone),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  flex: 5,
                  child: pw.Text('Item',
                      style: pw.TextStyle(
                          fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('Qty',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text('Total',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            ...receipt.items.map((item) {
              final variant = [
                if (item.size.isNotEmpty) 'Size: ${item.size}',
                if (item.color.isNotEmpty && item.color != 'Default')
                  'Color: ${item.color}',
              ].join(' • ');
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          flex: 5,
                          child: pw.Text(
                            item.productName,
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            '${item.qty}',
                            textAlign: pw.TextAlign.center,
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ),
                        pw.Expanded(
                          flex: 3,
                          child: pw.Text(
                            ApparelConstants.formatCurrency(item.subtotal,
                                currency: receipt.currency),
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ),
                      ],
                    ),
                    if (variant.isNotEmpty)
                      pw.Text(variant, style: const pw.TextStyle(fontSize: 7)),
                  ],
                ),
              );
            }),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            _metaRow(
              'Subtotal:',
              ApparelConstants.formatCurrency(receipt.subtotal,
                  currency: receipt.currency),
            ),
            if (receipt.discount > 0)
              _metaRow(
                'Discount:',
                '- ${ApparelConstants.formatCurrency(receipt.discount, currency: receipt.currency)}',
              ),
            if (receipt.tax > 0)
              _metaRow(
                'Tax (${receipt.taxRate.toStringAsFixed(0)}%):',
                '+ ${ApparelConstants.formatCurrency(receipt.tax, currency: receipt.currency)}',
              ),
            pw.SizedBox(height: 3),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL DUE:',
                    style: pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text(
                  ApparelConstants.formatCurrency(receipt.totalAmount,
                      currency: receipt.currency),
                  style: pw.TextStyle(
                      fontSize: 10, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            _metaRow('Payment:', receipt.paymentMethod),
            if (receipt.easypaisaTrxId.isNotEmpty)
              _metaRow('TRX ID:', receipt.easypaisaTrxId),
            pw.SizedBox(height: 6),
            pw.Text(
              'Thank you for shopping with us!\nExchange within 7 days with original receipt.\nPowered by Threadly POS',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 7),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _metaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
          pw.Text(value,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  static Future<void> printOrSavePdf(ReceiptData receipt) async {
    final bytes = await build80mmPdf(receipt);
    await Printing.layoutPdf(
      name: 'Threadly_${receipt.receiptNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static Future<void> shareDigitalReceipt(ReceiptData receipt) async {
    final bytes = await build80mmPdf(receipt);
    final summary = StringBuffer()
      ..writeln('${receipt.storeName} — Digital Receipt')
      ..writeln('Receipt #: ${receipt.receiptNumber}')
      ..writeln(
          'Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(receipt.date)}')
      ..writeln('Customer: ${receipt.customerName}')
      ..writeln('--- Items ---');
    for (final it in receipt.items) {
      summary.writeln(
          '• ${it.qty}x ${it.productName} (${it.size}) = ${ApparelConstants.formatCurrency(it.subtotal, currency: receipt.currency)}');
    }
    summary
      ..writeln('-------------')
      ..writeln(
          'Total Paid: ${ApparelConstants.formatCurrency(receipt.totalAmount, currency: receipt.currency)}')
      ..writeln('Thank you for shopping with ${receipt.storeName}!');

    await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          mimeType: 'application/pdf',
          name: 'Threadly_${receipt.receiptNumber}.pdf',
        ),
      ],
      text: summary.toString(),
      subject: 'Threadly Receipt ${receipt.receiptNumber}',
    );
  }
}
