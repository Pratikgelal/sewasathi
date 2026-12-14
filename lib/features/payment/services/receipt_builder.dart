import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/helpers.dart';
import '../models/payment_record.dart';

/// US-24: builds the PDF payment receipt on the phone.
class ReceiptBuilder {
  ReceiptBuilder._();

  static Future<Uint8List> build(PaymentRecord p) async {
    final doc = pw.Document();

    pw.Widget row(String label, String value, {bool bold = false}) {
      final style = pw.TextStyle(
        fontSize: 13,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      );
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: style),
            pw.Text(value, style: style),
          ],
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'SewaSathi',
              style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Payment receipt',
              style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 6),
            if (p.testMode)
              pw.Text(
                'TEST PAYMENT - no real money was charged',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.red700,
                ),
              ),
            pw.SizedBox(height: 18),
            pw.Divider(),
            row('Receipt reference', p.reference),
            row('Application ID', p.applicationId),
            row('Service', p.serviceName),
            row('Customer', p.customerName),
            row('Payment method', p.methodLabel),
            row('Paid on', Helpers.formatDateTime(p.paidAt)),
            pw.Divider(),
            row('Official government fee', Helpers.formatNpr(p.governmentFee)),
            row('SewaSathi service fee', Helpers.formatNpr(p.serviceFee)),
            row('Additional charges', Helpers.formatNpr(p.additionalCharges)),
            if (p.discount > 0)
              row('Promo ${p.promoCode}', '- ${Helpers.formatNpr(p.discount)}'),
            pw.Divider(),
            row('TOTAL PAID', Helpers.formatNpr(p.amount), bold: true),
            pw.SizedBox(height: 24),
            pw.Text(
              'Government fees may change. Keep this receipt as proof of payment.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}
