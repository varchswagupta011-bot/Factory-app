import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/searchable_dropdown.dart';

class OwnerOrdersTab extends StatelessWidget {
  const OwnerOrdersTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final pendingChanges = store.pendingChangeRequests;
    final orders = store.allOrders;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        if (pendingChanges.isNotEmpty) ...[
          SectionHeader(
            title: 'Pending Change Requests',
            trailing: StatusBadge(
              label: '${pendingChanges.length} open',
              color: AppTheme.amber,
              bgColor: AppTheme.amberBg,
            ),
          ),
          ...pendingChanges.map(
            (req) => SurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              color: const Color(0xFFFFFDF7),
              borderColor: const Color(0xFFFDE68A),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${req.orderNumber} · ${req.customerName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge.fromEntry(req.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    req.requestedChange,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => store.resolveChangeRequest(req.id, false),
                          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                          child: const Text('Reject'),
                        ),
                        FilledButton(
                          onPressed: () => store.resolveChangeRequest(req.id, true),
                          child: const Text('Approve Change'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        SectionHeader(
          title: 'Orders & Dispatch (${orders.length})',
          trailing: FilledButton.icon(
            onPressed: () => _openAddOrderSheet(context, store),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Add Order', style: TextStyle(fontSize: 12.5)),
          ),
        ),
        if (orders.isEmpty)
          const EmptyState(icon: Icons.inventory_2_outlined, message: 'No orders yet.')
        else
          ...orders.map((order) => _OrderCard(order: order)),
      ],
    );
  }

  void _openAddOrderSheet(BuildContext context, AppStore store) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _AddOrderSheet(),
    );
  }
}

class _AddOrderSheet extends StatefulWidget {
  const _AddOrderSheet();

  @override
  State<_AddOrderSheet> createState() => _AddOrderSheetState();
}

class _AddOrderSheetState extends State<_AddOrderSheet> {
  AppUser? _customer;
  VisorProduct? _pickedProduct;
  final TextEditingController _qtyCtrl = TextEditingController(text: '100');
  final TextEditingController _notesCtrl = TextEditingController();
  final List<OrderLineItem> _lines = [];

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    _customer ??= store.customers.isEmpty ? null : store.customers.first;
    final total = _lines.fold<double>(0, (s, l) => s + l.lineTotal);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Order (Owner)',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SearchableDropdownField<AppUser>(
                label: 'Customer',
                items: store.customers,
                value: _customer,
                searchHint: 'Search customer name or phone...',
                prefixIcon: Icons.storefront_outlined,
                itemTitle: (c) => c.name,
                itemSubtitle: (c) => c.phone,
                onChanged: (c) => setState(() {
                  _customer = c;
                  // Refresh rates if customer changed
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
                label: 'Search & Pick Product',
                items: store.products,
                value: _pickedProduct,
                searchHint: 'Search product name, SKU, or category...',
                prefixIcon: Icons.shield_outlined,
                itemTitle: (p) => p.name,
                itemSubtitle: (p) {
                  final rate = _customer == null
                      ? p.defaultRate
                      : store.rateForCustomer(_customer!.id, p.id);
                  return '${p.sku} · ${formatInr(rate)}/pc · Stock ${p.stockQty}';
                },
                onChanged: (p) => setState(() => _pickedProduct = p),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity (pcs)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: () {
                      final p = _pickedProduct;
                      final c = _customer;
                      final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
                      if (p == null || c == null || qty <= 0) return;
                      final rate = store.rateForCustomer(c.id, p.id);
                      setState(() {
                        _lines.add(OrderLineItem(
                          productId: p.id,
                          productName: p.name,
                          sku: p.sku,
                          qty: qty,
                          rate: rate,
                        ));
                        _pickedProduct = null;
                        _qtyCtrl.text = '100';
                      });
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Line'),
                  ),
                ],
              ),
              if (_lines.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.canvas,
                    borderRadius: BorderRadius.circular(12),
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
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: (_customer == null || _lines.isEmpty)
                    ? null
                    : () {
                        final ord = store.placeOrder(
                          customerId: _customer!.id,
                          items: List<OrderLineItem>.from(_lines),
                          notes: _notesCtrl.text.trim(),
                          initialStatus: OrderStatus.approved,
                        );
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Created ${ord.orderNumber} for ${ord.customerName}!',
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _lines.isEmpty
                      ? 'Add at least 1 product'
                      : 'Create Order (${formatInr(total)})',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final FactoryOrder order;

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();

    return SurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          order.orderNumber,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppTheme.ink,
                          ),
                        ),
                        if (order.linkedBillNumber.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.infoBg,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              order.linkedBillNumber,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.info,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${order.customerName} · ${formatDate(order.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.fromOrder(order.status),
            ],
          ),
          const SizedBox(height: 12),
          OrderProgressTrack(status: order.status),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: order.items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.productName,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${item.qty} × ${formatInr(item.rate)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          if (order.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${order.notes}',
              style: const TextStyle(fontSize: 12, color: AppTheme.inkSecondary),
            ),
          ],
          if (order.dispatchInfo.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.successBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_rounded,
                      size: 14, color: AppTheme.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.dispatchInfo,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatInr(order.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<OrderStatus>(
                onSelected: (status) async {
                  if (status == OrderStatus.dispatched) {
                    final note = await _askDispatchNote(context);
                    if (note != null) {
                      store.updateOrderStatus(order.id, status, dispatchInfo: note);
                    }
                  } else {
                    store.updateOrderStatus(order.id, status);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: OrderStatus.approved, child: Text('Mark Approved')),
                  PopupMenuItem(
                    value: OrderStatus.inProduction,
                    child: Text('Mark In Production'),
                  ),
                  PopupMenuItem(value: OrderStatus.ready, child: Text('Mark Ready')),
                  PopupMenuItem(
                    value: OrderStatus.dispatched,
                    child: Text('Mark Dispatched...'),
                  ),
                  PopupMenuItem(value: OrderStatus.rejected, child: Text('Reject')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sync_rounded, size: 16, color: AppTheme.ink),
                      SizedBox(width: 5),
                      Text(
                        'Update Status',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<String?> _askDispatchNote(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dispatch Details'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Vehicle / LR / Courier note',
            hintText: 'e.g., Tempo UP-16-AB-4421',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save & Dispatch'),
          ),
        ],
      ),
    );
  }
}
