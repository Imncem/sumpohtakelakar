import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/invoice_status.dart';
import '../providers/invoice_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/invoice_status_chip.dart';
import 'invoice_form_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  InvoiceDetailScreen({super.key, required this.invoiceId});

  final String invoiceId;
  final _currency = NumberFormat.currency(symbol: 'RM');
  final _dateFormat = DateFormat.yMMMd();

  @override
  Widget build(BuildContext context) {
    return Consumer<InvoiceProvider>(
      builder: (context, provider, _) {
        Invoice? invoice;
        try {
          invoice = provider.invoices.firstWhere((i) => i.id == invoiceId);
        } catch (_) {
          invoice = null;
        }

        if (invoice == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Invoice')),
            body: const Center(child: Text('Invoice not found')),
          );
        }

        final currentInvoice = invoice;

        final customer =
            findCustomerForInvoice(currentInvoice, provider.customers) ??
                Customer(name: 'Unknown', id: '');
        final status = currentInvoice.effectiveStatus(DateTime.now());

        return Scaffold(
          appBar: AppBar(
            title: Text(currentInvoice.number ?? 'Invoice'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          InvoiceFormScreen(invoice: currentInvoice),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Delete invoice'),
                      content: const Text(
                          'This will permanently remove the invoice. Continue?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await provider.deleteInvoice(currentInvoice.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (customer.email != null) Text(customer.email!),
                      if (customer.phone != null) Text(customer.phone!),
                      if (customer.address != null) Text(customer.address!),
                    ],
                  ),
                  InvoiceStatusChip(status: status),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 20,
                children: [
                  _infoTile(
                      'Issue date', _dateFormat.format(currentInvoice.issueDate)),
                  _infoTile('Due date', _dateFormat.format(currentInvoice.dueDate)),
                  _infoTile('Invoice #', currentInvoice.number ?? '-'),
                ],
              ),
              const SizedBox(height: 20),
              Text('Line items',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...currentInvoice.items.map(
                (item) => ListTile(
                  title: Text(item.description),
                  subtitle:
                      Text('${item.quantity} x ${_currency.format(item.unitPrice)}'),
                  trailing: Text(_currency.format(item.lineTotal)),
                ),
              ),
              const Divider(),
              _totalRow('Subtotal', currentInvoice.subtotal),
              _totalRow('Tax (${currentInvoice.taxRate.toStringAsFixed(1)}%)',
                  currentInvoice.tax),
              _totalRow('Total', currentInvoice.total, isBold: true),
              if ((currentInvoice.notes ?? '').isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Notes', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(currentInvoice.notes!),
              ],
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton.icon(
                    onPressed: status == InvoiceStatus.paid
                        ? null
                        : () => provider.updateStatus(
                            currentInvoice.id, InvoiceStatus.paid),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Mark paid'),
                  ),
                  OutlinedButton.icon(
                    onPressed: status == InvoiceStatus.sent ||
                            status == InvoiceStatus.paid
                        ? null
                        : () => provider.updateStatus(
                            currentInvoice.id, InvoiceStatus.sent),
                    icon: const Icon(Icons.send),
                    label: const Text('Mark sent'),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Share PDF'),
                    onPressed: () async {
                      final pdfService = PdfService();
                      final bytes = await pdfService.buildInvoicePdf(
                        invoice: currentInvoice,
                        customer: customer,
                      );
                      await Printing.sharePdf(
                        bytes: bytes,
                        filename: '${currentInvoice.number ?? 'invoice'}.pdf',
                      );
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.print),
                    label: const Text('Print'),
                    onPressed: () async {
                      final pdfService = PdfService();
                      await Printing.layoutPdf(
                        onLayout: (_) => pdfService.buildInvoicePdf(
                          invoice: currentInvoice,
                          customer: customer,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _totalRow(String label, double value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            _currency.format(value),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            )),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}
