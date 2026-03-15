import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../models/invoice_status.dart';

class InvoiceRepository {
  InvoiceRepository(this._db);

  final AppDatabase _db;

  Future<List<Customer>> fetchCustomers() async {
    final rows = await _db.select(_db.dbCustomers).get();
    return rows
        .map(
          (c) => Customer(
            id: c.id,
            name: c.name,
            email: c.email,
            phone: c.phone,
            address: c.address,
          ),
        )
        .toList();
  }

  Future<void> addCustomer(Customer customer) async {
    await _db.into(_db.dbCustomers).insert(
          DbCustomersCompanion.insert(
            id: customer.id,
            name: customer.name,
            email: Value(customer.email),
            phone: Value(customer.phone),
            address: Value(customer.address),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<void> updateCustomer(Customer customer) async {
    await (_db.update(_db.dbCustomers)..where((c) => c.id.equals(customer.id)))
        .write(
      DbCustomersCompanion(
        name: Value(customer.name),
        email: Value(customer.email),
        phone: Value(customer.phone),
        address: Value(customer.address),
      ),
    );
  }

  Future<bool> deleteCustomer(String customerId) async {
    final invoiceCount = await (_db.selectOnly(_db.dbInvoices)
          ..addColumns([_db.dbInvoices.id.count()])
          ..where(_db.dbInvoices.customerId.equals(customerId)))
        .map((row) => row.read<int>(_db.dbInvoices.id.count()) ?? 0)
        .getSingle();

    if (invoiceCount > 0) return false;

    await (_db.delete(_db.dbCustomers)..where((c) => c.id.equals(customerId)))
        .go();
    return true;
  }

  Future<List<Invoice>> fetchInvoices() async {
    final invoices = await _db.select(_db.dbInvoices).get();
    if (invoices.isEmpty) return [];

    final ids = invoices.map((e) => e.id).toList();
    final itemsRows = await (_db.select(_db.dbInvoiceItems)
          ..where((row) => row.invoiceId.isIn(ids)))
        .get();

    final groupedItems = <String, List<DbInvoiceItem>>{};
    for (final item in itemsRows) {
      groupedItems.putIfAbsent(item.invoiceId, () => []).add(item);
    }

    return invoices
        .map(
          (row) => Invoice(
            id: row.id,
            number: row.number,
            customerId: row.customerId,
            issueDate: row.issueDate,
            dueDate: row.dueDate,
            items: (groupedItems[row.id] ?? [])
                .map(
                  (i) => InvoiceItem(
                    description: i.description,
                    quantity: i.quantity,
                    unitPrice: i.unitPrice,
                  ),
                )
                .toList(),
            taxRate: row.taxRate,
            notes: row.notes,
            status: invoiceStatusFromString(row.status),
          ),
        )
        .toList();
  }

  Future<Invoice> createInvoice(Invoice invoice) async {
    return _db.transaction(() async {
      final seq = await _reserveSequence(invoice.issueDate.year);
      final number = 'INV-${invoice.issueDate.year}-${seq.toString().padLeft(4, '0')}';
      final newInvoice = invoice.copyWith(
        id: invoice.id.isEmpty ? const Uuid().v4() : invoice.id,
        number: number,
      );

      await _db.into(_db.dbInvoices).insert(
            DbInvoicesCompanion.insert(
              id: newInvoice.id,
              number: newInvoice.number!,
              customerId: newInvoice.customerId,
              issueDate: newInvoice.issueDate,
              dueDate: newInvoice.dueDate,
              taxRate: Value(newInvoice.taxRate),
              notes: Value(newInvoice.notes),
              status: Value(newInvoice.status.name),
            ),
          );

      await _db.batch((batch) {
        batch.insertAll(
          _db.dbInvoiceItems,
          newInvoice.items
              .map(
                (i) => DbInvoiceItemsCompanion.insert(
                  invoiceId: newInvoice.id,
                  description: i.description,
                  quantity: i.quantity,
                  unitPrice: i.unitPrice,
                ),
              )
              .toList(),
        );
      });

      return newInvoice;
    });
  }

  Future<void> updateInvoice(Invoice invoice) async {
    await _db.transaction(() async {
      await (_db.update(_db.dbInvoices)..where((row) => row.id.equals(invoice.id)))
          .write(
        DbInvoicesCompanion(
          number: Value(invoice.number ?? ''),
          customerId: Value(invoice.customerId),
          issueDate: Value(invoice.issueDate),
          dueDate: Value(invoice.dueDate),
          taxRate: Value(invoice.taxRate),
          notes: Value(invoice.notes),
          status: Value(invoice.status.name),
        ),
      );

      await (_db.delete(_db.dbInvoiceItems)
            ..where((row) => row.invoiceId.equals(invoice.id)))
          .go();

      await _db.batch((batch) {
        batch.insertAll(
          _db.dbInvoiceItems,
          invoice.items
              .map(
                (i) => DbInvoiceItemsCompanion.insert(
                  invoiceId: invoice.id,
                  description: i.description,
                  quantity: i.quantity,
                  unitPrice: i.unitPrice,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<void> deleteInvoice(String id) async {
    await (_db.delete(_db.dbInvoices)..where((row) => row.id.equals(id))).go();
  }

  Future<void> updateStatus(String id, InvoiceStatus status) async {
    await (_db.update(_db.dbInvoices)..where((row) => row.id.equals(id))).write(
      DbInvoicesCompanion(status: Value(status.name)),
    );
  }

  Future<int> _reserveSequence(int year) async {
    final existing = await (_db.select(_db.invoiceSequences)
          ..where((row) => row.year.equals(year)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.invoiceSequences).insert(
            InvoiceSequencesCompanion.insert(
              year: Value(year),
              nextValue: 2,
            ),
          );
      return 1;
    }

    final next = existing.nextValue;
    await (_db.update(_db.invoiceSequences)..where((row) => row.year.equals(year)))
        .write(
      InvoiceSequencesCompanion(nextValue: Value(next + 1)),
    );
    return next;
  }
}
