import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/invoice.dart';
import '../models/invoice_status.dart';
import '../providers/invoice_provider.dart';
import '../widgets/invoice_status_chip.dart';
import 'invoice_detail_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final _searchController = TextEditingController();
  InvoiceStatus? _statusFilter;
  final _currency = NumberFormat.currency(symbol: 'RM');
  final _dateFormat = DateFormat.yMMMd();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer<InvoiceProvider>(
      builder: (context, provider, _) {
        final query = _searchController.text.trim().toLowerCase();
        final invoices = provider.invoices.where((invoice) {
          final effective = invoice.effectiveStatus(DateTime.now());
          final matchesStatus =
              _statusFilter == null || effective == _statusFilter;
          final customer = findCustomerForInvoice(invoice, provider.customers);
          final matchesQuery = query.isEmpty ||
              (invoice.number?.toLowerCase().contains(query) ?? false) ||
              (customer?.name.toLowerCase().contains(query) ?? false);
          return matchesStatus && matchesQuery;
        }).toList();

        // Sort invoices by date (newest first)
        invoices.sort((a, b) => b.issueDate.compareTo(a.issueDate));

        return Column(
          children: [
            // Search and Filter Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  bottom: BorderSide(
                    color: colorScheme.outlineVariant.withOpacity(0.5),
                  ),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search by invoice # or customer',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 20),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      PopupMenuButton<InvoiceStatus?>(
                        initialValue: _statusFilter,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (value) =>
                            setState(() => _statusFilter = value),
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: null,
                            child: Row(
                              children: [
                                Icon(Icons.clear_all, size: 20),
                                SizedBox(width: 12),
                                Text('All statuses'),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(),
                          ...InvoiceStatus.values.map(
                            (s) => PopupMenuItem(
                              value: s,
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _statusColor(s),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(invoiceStatusLabel(s)),
                                ],
                              ),
                            ),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _statusFilter != null
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _statusFilter != null
                                  ? colorScheme.primary
                                  : colorScheme.outline.withOpacity(0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.filter_list,
                                size: 18,
                                color: _statusFilter != null
                                    ? colorScheme.onPrimaryContainer
                                    : colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _statusFilter == null
                                    ? 'Filter'
                                    : invoiceStatusLabel(_statusFilter!),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _statusFilter != null
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Results Count and Quick Stats
                  if (provider.invoices.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          query.isEmpty && _statusFilter == null
                              ? '${provider.invoices.length} ${provider.invoices.length == 1 ? 'invoice' : 'invoices'}'
                              : '${invoices.length} of ${provider.invoices.length} ${provider.invoices.length == 1 ? 'invoice' : 'invoices'}',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                        const Spacer(),
                        if (_statusFilter == null) ...[
                          _QuickStatChip(
                            label: 'Overdue',
                            count: provider.invoices
                                .where((i) =>
                                    i.effectiveStatus(DateTime.now()) ==
                                    InvoiceStatus.overdue)
                                .length,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 8),
                          _QuickStatChip(
                            label: 'Unpaid',
                            count: provider.invoices
                                .where((i) =>
                                    i.effectiveStatus(DateTime.now()) ==
                                        InvoiceStatus.sent ||
                                    i.effectiveStatus(DateTime.now()) ==
                                        InvoiceStatus.overdue)
                                .length,
                            color: Colors.orange,
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Invoice List
            Expanded(
              child: invoices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color:
                                  colorScheme.primaryContainer.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              query.isNotEmpty || _statusFilter != null
                                  ? Icons.search_off
                                  : Icons.receipt_long_outlined,
                              size: 64,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            query.isNotEmpty || _statusFilter != null
                                ? 'No invoices found'
                                : 'No invoices yet',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            query.isNotEmpty || _statusFilter != null
                                ? 'Try adjusting your search or filter'
                                : 'Create your first invoice to get started',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      itemCount: invoices.length,
                      itemBuilder: (context, index) {
                        final invoice = invoices[index];
                        final status = invoice.effectiveStatus(DateTime.now());
                        final customer =
                            findCustomerForInvoice(invoice, provider.customers);
                        final isOverdue = status == InvoiceStatus.overdue;

                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isOverdue
                                  ? Colors.red.withOpacity(0.3)
                                  : colorScheme.outlineVariant,
                              width: isOverdue ? 2 : 1,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => InvoiceDetailScreen(
                                    invoiceId: invoice.id,
                                  ),
                                ),
                              );
                              setState(() {});
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  // Avatar
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor:
                                        colorScheme.primaryContainer,
                                    child: Text(
                                      (customer?.name.isNotEmpty ?? false)
                                          ? customer!.name[0].toUpperCase()
                                          : '#',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),

                                  // Invoice Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                invoice.number ?? 'New invoice',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            InvoiceStatusChip(status: status),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.person_outline,
                                              size: 14,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                customer?.name ?? 'No customer',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Icon(
                                              isOverdue
                                                  ? Icons.warning_amber_rounded
                                                  : Icons.calendar_today,
                                              size: 14,
                                              color: isOverdue
                                                  ? Colors.red
                                                  : colorScheme
                                                      .onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Due ${_dateFormat.format(invoice.dueDate)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: isOverdue
                                                        ? Colors.red
                                                        : colorScheme
                                                            .onSurfaceVariant,
                                                    fontWeight: isOverdue
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(width: 16),

                                  // Amount
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _currency.format(invoice.total),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.primary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Icon(
                                        Icons.chevron_right,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Color _statusColor(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.draft:
        return Colors.grey;
      case InvoiceStatus.sent:
        return Colors.blue;
      case InvoiceStatus.paid:
        return Colors.green;
      case InvoiceStatus.overdue:
        return Colors.red;
    }
  }
}

class _QuickStatChip extends StatelessWidget {
  const _QuickStatChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
