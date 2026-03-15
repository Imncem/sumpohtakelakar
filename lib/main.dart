import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_database.dart';
import 'providers/invoice_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/invoice_repository.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  final repository = InvoiceRepository(database);
  final invoiceProvider = InvoiceProvider(repository);
  await invoiceProvider.load();

  runApp(InvoiceApp(invoiceProvider: invoiceProvider));
}

class InvoiceApp extends StatelessWidget {
  const InvoiceApp({super.key, required this.invoiceProvider});

  final InvoiceProvider invoiceProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: invoiceProvider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) => MaterialApp(
          title: 'Invoice Manager',
          themeMode: themeProvider.mode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
