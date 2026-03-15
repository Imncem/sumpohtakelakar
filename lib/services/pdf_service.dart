import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/invoice_status.dart';

class PdfService {
  final _currency = NumberFormat.currency(symbol: 'RM');
  final _dateFormat = DateFormat.yMMMd();

  Future<Uint8List> buildInvoicePdf({
    required Invoice invoice,
    required Customer customer,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          _header(invoice, customer),
          pw.SizedBox(height: 20),
          _itemsTable(invoice),
          pw.SizedBox(height: 20),
          _totals(invoice),
          if ((invoice.notes ?? '').isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text('Notes', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Text(invoice.notes ?? ''),
          ],
        ],
      ),
    );
    return doc.save();
  }

  pw.Widget _header(Invoice invoice, Customer customer) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('INVOICE', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Invoice #: ${invoice.number ?? '-'}'),
            pw.Text('Status: ${invoiceStatusLabel(invoice.effectiveStatus(DateTime.now()))}'),
            pw.Text('Issue date: ${_dateFormat.format(invoice.issueDate)}'),
            pw.Text('Due date: ${_dateFormat.format(invoice.dueDate)}'),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(customer.name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            if (customer.email != null) pw.Text(customer.email!),
            if (customer.phone != null) pw.Text(customer.phone!),
            if (customer.address != null) pw.Text(customer.address!),
          ],
        ),
      ],
    );
  }

  pw.Widget _itemsTable(Invoice invoice) {
    final headers = ['Description', 'Qty', 'Price', 'Total'];
    final data = invoice.items
        .map((item) => [
              item.description,
              item.quantity.toStringAsFixed(2),
              _currency.format(item.unitPrice),
              _currency.format(item.lineTotal),
            ])
        .toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      cellAlignment: pw.Alignment.centerLeft,
      cellStyle: pw.TextStyle(fontSize: 10),
      headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(1.5),
        3: const pw.FlexColumnWidth(1.5),
      },
    );
  }

  pw.Widget _totals(Invoice invoice) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          _totalRow('Subtotal', _currency.format(invoice.subtotal)),
          _totalRow('Tax (${invoice.taxRate.toStringAsFixed(1)}%)',
              _currency.format(invoice.tax)),
          _totalRow('Total', _currency.format(invoice.total),
              isBold: true, fontSize: 14),
        ],
      ),
    );
  }

  pw.Widget _totalRow(String label, String value,
      {bool isBold = false, double fontSize = 12}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: fontSize,
              )),
          pw.SizedBox(width: 12),
          pw.Text(value,
              style: pw.TextStyle(
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: fontSize,
              )),
        ],
      ),
    );
  }
}
