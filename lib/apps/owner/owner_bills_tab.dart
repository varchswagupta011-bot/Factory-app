import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/bill_preview_card.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/searchable_dropdown.dart';

/// Owner-only ERPNext-style Sales Invoice / Bill Builder.
/// - Search + Dropdown hybrid for Customer AND Products
/// - Auto-creates a linked Order by default
/// - Crisp ERPNext-style preview & PNG share
class OwnerBillsTab extends StatefulWidget {
  const OwnerBillsTab({super.key});

  @override
  State<OwnerBillsTab> createState() => _OwnerBillsTabState();
}

class _OwnerBillsTabState extends State<OwnerBillsTab> {
  String? _selectedCustomerId;
  VisorProduct? _pickedProduct;
  final TextEditingController _qtyCtrl = TextEditingController(text: '100');
  final TextEditingController _notesCtrl = TextEditingController();
  final List<OrderLineItem> _lines = [];
  final GlobalKey _previewKey = GlobalKey();
  bool _createMatchingOrder = true;
  bool _includePreviousBalance = false;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _addLine(AppStore store, AppUser customer) {
    final p = _pickedProduct;
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (p == null || qty <= 0) return;

    final rate = store.rateForCustomer(customer.id, p.id);
    setState(() {
      final existingIdx = _lines.indexWhere((l) => l.productId == p.id);
      if (existingIdx != -1) {
        final prev = _lines[existingIdx];
        _lines[existingIdx] = OrderLineItem(
          productId: p.id,
          productName: p.name,
          sku: p.sku,
          qty: prev.qty + qty,
          rate: rate,
        );
      } else {
        _lines.add(OrderLineItem(
          productId: p.id,
          productName: p.name,
          sku: p.sku,
          qty: qty,
          rate: rate,
        ));
      }
      _pickedProduct = null;
      _qtyCtrl.text = '100';
    });
  }

  InvoiceBill? _buildDraftBill(AppStore store, AppUser customer) {
    if (_lines.isEmpty) return null;
    final prevDue = _includePreviousBalance
        ? store.summaryForParty(PartyType.customer, customer.id).balanceDue
        : 0.0;
    return InvoiceBill(
      id: 'preview',
      billNumber: 'PREVIEW',
      customerId: customer.id,
      customerName: customer.name,
      customerPhone: customer.phone,
      customerEmail: customer.email,
      items: List<OrderLineItem>.from(_lines),
      createdAt: DateTime.now(),
      notes: _notesCtrl.text.trim(),
      previousBalance: prevDue,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final customers = store.customers;
    if (customers.isEmpty) {
      return const EmptyState(
        icon: Icons.person_add_outlined,
        message: 'Add a customer from Home (or let them sign in with Google).',
      );
    }

    _selectedCustomerId ??= customers.first.id;
    final selectedCustomer = store.userById(_selectedCustomerId!) ?? customers.first;
    final draftBill = _buildDraftBill(store, selectedCustomer);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        const SectionHeader(title: 'New Sales Invoice (ERPNext Style)'),
        SurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SearchableDropdownField<AppUser>(
                label: 'Customer (rates auto-fill)',
                items: customers,
                value: selectedCustomer,
                searchHint: 'Search customer name or phone...',
                prefixIcon: Icons.storefront_outlined,
                itemTitle: (c) => c.name,
                itemSubtitle: (c) => c.phone,
                onChanged: (c) => setState(() {
                  _selectedCustomerId = c.id;
                  for (var i = 0; i < _lines.length; i++) {
                    final l = _lines[i];
                    _lines[i] = OrderLineItem(
                      productId: l.productId,
                      productName: l.productName,
                      sku: l.sku,
                      qty: l.qty,
                      rate: store.rateForCustomer(c.id, l.productId),
                    );
                  }
                }),
              ),
              const SizedBox(height: 12),
              SearchableDropdownField<VisorProduct>(
                label: 'Search & Add Product',
                items: store.products,
                value: _pickedProduct,
                searchHint: 'Search product name, SKU, or category...',
                prefixIcon: Icons.shield_outlined,
                itemTitle: (p) => p.name,
                itemSubtitle: (p) =>
                    '${p.sku} · ${formatInr(store.rateForCustomer(selectedCustomer.id, p.id))}/pc · Stock ${p.stockQty}',
                onChanged: (p) => setState(() => _pickedProduct = p),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Qty (pcs)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _pickedProduct == null
                        ? null
                        : () => _addLine(store, selectedCustomer),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Item'),
                  ),
                ],
              ),
              if (_lines.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    children: List.generate(_lines.length, (i) {
                      final l = _lines[i];
                      return ListTile(
                        dense: true,
                        title: Text(l.productName,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${l.qty} pcs × ${formatInr(l.rate)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatInr(l.lineTotal),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 17),
                              onPressed: () => setState(() => _lines.removeAt(i)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Remarks / Transport Note (optional)',
                  prefixIcon: Icon(Icons.note_alt_outlined, size: 18),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Also create matching Order automatically',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Enabled by default so Orders & Bills stay synced',
                  style: TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
                value: _createMatchingOrder,
                onChanged: (v) => setState(() => _createMatchingOrder = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Include previous balance on bill',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'OFF by default — turn on only when you want old due shown',
                  style: TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
                value: _includePreviousBalance,
                onChanged: (v) => setState(() => _includePreviousBalance = v),
              ),
            ],
          ),
        ),
        if (draftBill != null) ...[
          const SizedBox(height: 20),
          const SectionHeader(title: 'Invoice Preview'),
          BillPreviewCard(bill: draftBill, boundaryKey: _previewKey),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => shareBillAsPng(
                    context: context,
                    boundaryKey: _previewKey,
                    billNumber: 'VISOR-INVOICE-DRAFT',
                  ),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Share PNG'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    final saved = store.createAndSendImageBill(
                      customerId: selectedCustomer.id,
                      items: List<OrderLineItem>.from(_lines),
                      notes: _notesCtrl.text.trim(),
                      createOrder: _createMatchingOrder,
                      includePreviousBalance: _includePreviousBalance,
                    );
                    setState(() {
                      _lines.clear();
                      _notesCtrl.clear();
                      _includePreviousBalance = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          saved.linkedOrderNumber.isEmpty
                              ? 'Sent ${saved.billNumber} (+ ${formatInr(saved.totalAmount)} ledger).'
                              : 'Sent ${saved.billNumber} & created ${saved.linkedOrderNumber}!',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Send Invoice'),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        const SectionHeader(title: 'Sent Invoices History'),
        ...store.allInvoices.map(
          (bill) => SurfaceCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => _openBillDialog(context, bill),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.infoBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, color: AppTheme.info),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bill.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        [
                          bill.billNumber,
                          formatDate(bill.createdAt),
                          if (bill.linkedOrderNumber.isNotEmpty) bill.linkedOrderNumber,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '+ ${formatInr(bill.totalAmount)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openBillDialog(BuildContext context, InvoiceBill bill) {
    final shareKey = GlobalKey();
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BillPreviewCard(bill: bill, boundaryKey: shareKey),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: () => shareBillAsPng(
                      context: context,
                      boundaryKey: shareKey,
                      billNumber: bill.billNumber,
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Share PNG'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
