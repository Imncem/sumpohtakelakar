import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class DbCustomers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get email => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class DbInvoices extends Table {
  TextColumn get id => text()();
  TextColumn get number => text()();
  TextColumn get customerId =>
      text().references(DbCustomers, #id, onDelete: KeyAction.restrict)();
  DateTimeColumn get issueDate => dateTime()();
  DateTimeColumn get dueDate => dateTime()();
  RealColumn get taxRate => real().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  TextColumn get status =>
      text().withDefault(const Constant('draft'))(); // matches enum name

  @override
  Set<Column> get primaryKey => {id};
}

class DbInvoiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceId =>
      text().references(DbInvoices, #id, onDelete: KeyAction.cascade)();
  TextColumn get description => text()();
  RealColumn get quantity => real()();
  RealColumn get unitPrice => real()();
}

class InvoiceSequences extends Table {
  IntColumn get year => integer()();
  IntColumn get nextValue => integer()();

  @override
  Set<Column> get primaryKey => {year};
}

@DriftDatabase(
  tables: [DbCustomers, DbInvoices, DbInvoiceItems, InvoiceSequences],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'invoice_app.db'));
    return NativeDatabase.createInBackground(file);
  });
}
