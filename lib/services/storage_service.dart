import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/invoice.dart';

class StorageService {
  StorageService._(this._prefs);

  static const _customersKey = 'customers_v1';
  static const _invoicesKey = 'invoices_v1';
  static const _sequencePrefix = 'invoice_seq_';

  final SharedPreferences _prefs;

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  List<Customer> loadCustomers() {
    final raw = _prefs.getString(_customersKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Customer.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  List<Invoice> loadInvoices() {
    final raw = _prefs.getString(_invoicesKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCustomers(List<Customer> customers) async {
    final encoded = jsonEncode(customers.map((e) => e.toJson()).toList());
    await _prefs.setString(_customersKey, encoded);
  }

  Future<void> saveInvoices(List<Invoice> invoices) async {
    final encoded = jsonEncode(invoices.map((e) => e.toJson()).toList());
    await _prefs.setString(_invoicesKey, encoded);
  }

  int nextInvoiceSequence(int year) {
    final key = '$_sequencePrefix$year';
    final current = _prefs.getInt(key) ?? 1;
    _prefs.setInt(key, current + 1);
    return current;
  }
}
