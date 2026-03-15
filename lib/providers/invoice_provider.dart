import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/invoice_status.dart';
import '../repositories/invoice_repository.dart';

class InvoiceProvider extends ChangeNotifier {
  InvoiceProvider(this._repository);

  final InvoiceRepository _repository;

  List<Customer> customers = [];
  List<Invoice> invoices = [];
  bool isLoaded = false;

  Future<void> load() async {
    customers = await _repository.fetchCustomers();
    invoices = await _repository.fetchInvoices();
    isLoaded = true;
    notifyListeners();
  }

  Future<void> addCustomer(Customer customer) async {
    await _repository.addCustomer(customer);
    customers = await _repository.fetchCustomers();
    notifyListeners();
  }

  Future<void> updateCustomer(Customer customer) async {
    await _repository.updateCustomer(customer);
    final index = customers.indexWhere((c) => c.id == customer.id);
    if (index != -1) {
      customers[index] = customer;
    }
    notifyListeners();
  }

  Future<bool> deleteCustomer(String customerId) async {
    final deleted = await _repository.deleteCustomer(customerId);
    if (deleted) {
      customers.removeWhere((c) => c.id == customerId);
      notifyListeners();
    }
    return deleted;
  }

  Future<Invoice> createInvoice(Invoice invoice) async {
    final created = await _repository.createInvoice(invoice);
    invoices.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<void> updateInvoice(Invoice invoice) async {
    await _repository.updateInvoice(invoice);
    final index = invoices.indexWhere((i) => i.id == invoice.id);
    if (index != -1) {
      invoices[index] = invoice;
      notifyListeners();
    }
  }

  Future<void> deleteInvoice(String id) async {
    await _repository.deleteInvoice(id);
    invoices.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  Future<void> updateStatus(String id, InvoiceStatus status) async {
    await _repository.updateStatus(id, status);
    final index = invoices.indexWhere((i) => i.id == id);
    if (index != -1) {
      invoices[index] = invoices[index].copyWith(status: status);
      notifyListeners();
    }
  }
}
