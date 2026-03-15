import 'package:uuid/uuid.dart';

import 'customer.dart';
import 'invoice_item.dart';
import 'invoice_status.dart';

class Invoice {
  Invoice({
    String? id,
    this.number,
    required this.customerId,
    required this.issueDate,
    required this.dueDate,
    required this.items,
    this.taxRate = 0,
    this.notes,
    this.status = InvoiceStatus.draft,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String? number;
  final String customerId;
  final DateTime issueDate;
  final DateTime dueDate;
  final List<InvoiceItem> items;
  final double taxRate;
  final String? notes;
  final InvoiceStatus status;

  double get subtotal =>
      items.fold(0, (sum, item) => sum + item.lineTotal);

  double get tax => subtotal * (taxRate / 100);

  double get total => subtotal + tax;

  InvoiceStatus effectiveStatus(DateTime now) {
    if (status == InvoiceStatus.paid) return InvoiceStatus.paid;
    if (dueDate.isBefore(DateTime(now.year, now.month, now.day))) {
      return InvoiceStatus.overdue;
    }
    return status;
  }

  Invoice copyWith({
    String? id,
    String? number,
    String? customerId,
    DateTime? issueDate,
    DateTime? dueDate,
    List<InvoiceItem>? items,
    double? taxRate,
    String? notes,
    InvoiceStatus? status,
  }) {
    return Invoice(
      id: id ?? this.id,
      number: number ?? this.number,
      customerId: customerId ?? this.customerId,
      issueDate: issueDate ?? this.issueDate,
      dueDate: dueDate ?? this.dueDate,
      items: items ?? List<InvoiceItem>.from(this.items),
      taxRate: taxRate ?? this.taxRate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
    );
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] as String,
      number: json['number'] as String?,
      customerId: json['customerId'] as String,
      issueDate: DateTime.parse(json['issueDate'] as String),
      dueDate: DateTime.parse(json['dueDate'] as String),
      items: (json['items'] as List<dynamic>)
          .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      taxRate: (json['taxRate'] as num).toDouble(),
      notes: json['notes'] as String?,
      status: invoiceStatusFromString(json['status'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'customerId': customerId,
      'issueDate': issueDate.toIso8601String(),
      'dueDate': dueDate.toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
      'taxRate': taxRate,
      'notes': notes,
      'status': status.name,
    };
  }
}

Customer? findCustomerForInvoice(
  Invoice invoice,
  List<Customer> customers,
) {
  try {
    return customers.firstWhere((c) => c.id == invoice.customerId);
  } catch (_) {
    return null;
  }
}
