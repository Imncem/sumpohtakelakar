import 'package:flutter/material.dart';

import '../models/invoice_status.dart';

class InvoiceStatusChip extends StatelessWidget {
  const InvoiceStatusChip({super.key, required this.status});

  final InvoiceStatus status;

  Color _color(BuildContext context) {
    switch (status) {
      case InvoiceStatus.draft:
        return Colors.grey.shade400;
      case InvoiceStatus.sent:
        return Colors.blue.shade400;
      case InvoiceStatus.paid:
        return Colors.green.shade500;
      case InvoiceStatus.overdue:
        return Colors.red.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(
        invoiceStatusLabel(status),
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: _color(context),
    );
  }
}
