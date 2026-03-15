enum InvoiceStatus { draft, sent, paid, overdue }

InvoiceStatus invoiceStatusFromString(String value) {
  return InvoiceStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => InvoiceStatus.draft,
  );
}

String invoiceStatusLabel(InvoiceStatus status) {
  switch (status) {
    case InvoiceStatus.draft:
      return 'Draft';
    case InvoiceStatus.sent:
      return 'Sent';
    case InvoiceStatus.paid:
      return 'Paid';
    case InvoiceStatus.overdue:
      return 'Overdue';
  }
}
