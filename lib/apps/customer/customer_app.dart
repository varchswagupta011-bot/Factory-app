import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/auth_screens.dart';
import '../../widgets/bill_preview_card.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/language_picker.dart';
import '../../widgets/visor_product_image.dart';

/// Customer App:
/// 1. Google OAuth login -> then enter Name & Phone Number onboarding
/// 2. Proper visual visor catalog (search, categories, stock badge, custom rates)
/// 3. Orders, dispatch tracker, change requests & ERPNext-style invoices/ledger (+/-)
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, this.skipAuthForTest = false});

  final bool skipAuthForTest;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _index = 0;
  String _search = '';
  String _category = 'All';
  final Map<String, TextEditingController> _qtyCtrls = {};
  final TextEditingController _orderNotesCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in _qtyCtrls.values) {
      c.dispose();
    }
    _orderNotesCtrl.dispose();
    super.dispose();
  }

  TextEditingController _qtyCtrl(String productId) =>
      _qtyCtrls.putIfAbsent(productId, () => TextEditingController());

  void _bumpQty(String productId, int delta) {
    final ctrl = _qtyCtrl(productId);
    final current = int.tryParse(ctrl.text.trim()) ?? 0;
    final next = (current + delta).clamp(0, 999999);
    ctrl.text = next == 0 ? '' : '$next';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();

    if (!widget.skipAuthForTest && store.isRestoringSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!widget.skipAuthForTest && !store.customerAuthenticated) {
      return CustomerGoogleLoginScreen(
        onSignedIn: (email) => store.signInCustomerWithGoogle(email: email),
        onLiveGoogleSignIn: store.isLiveFirebase
            ? () => store.signInCustomerWithGoogleLive()
            : null,
      );
    }

    final customer = store.userById(store.activeCustomerId);
    if (customer == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!widget.skipAuthForTest && !customer.profileComplete) {
      return CustomerProfileSetupScreen(
        email: customer.email,
        onSave: (name, phone) => store.completeCustomerProfile(
          customerId: customer.id,
          name: name,
          phone: phone,
        ),
      );
    }

    final orders = store.ordersForCustomer(customer.id);
    final bills = store.invoicesForCustomer(customer.id);
    final summary = store.summaryForParty(PartyType.customer, customer.id);
    final ledgerRows = store.ledgerRowsWithBalance(PartyType.customer, customer.id);

    final tabs = [
      _buildCatalogTab(context, store, customer),
      _buildMyOrdersTab(context, store, customer, orders),
      _buildBillsAndLedgerTab(context, bills, summary, ledgerRows),
    ];

    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(customer.name),
            Text(
              customer.phone.isEmpty ? customer.email : customer.phone,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkSecondary,
              ),
            ),
          ],
        ),
        actions: [
          const LanguageCornerButton(),
          if (!widget.skipAuthForTest)
            IconButton(
              tooltip: s.signOut,
              icon: const Icon(Icons.logout_rounded, size: 20),
              onPressed: () => store.signOutCustomer(),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront_rounded),
            label: s.tabCatalog,
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_shipping_outlined),
            selectedIcon: const Icon(Icons.local_shipping_rounded),
            label: s.tabMyOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: s.tabBills,
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogTab(BuildContext context, AppStore store, AppUser customer) {
    final s = AppStrings.of(context);
    final categories = store.productCategories;
    final q = _search.trim().toLowerCase();
    final visibleProducts = store.products.where((p) {
      final matchesCat = _category == 'All' || p.category == _category;
      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

    double cartTotal = 0;
    int cartPieces = 0;
    final selectedItems = <OrderLineItem>[];
    for (final p in store.products) {
      final qty = int.tryParse(_qtyCtrl(p.id).text.trim()) ?? 0;
      if (qty > 0) {
        final rate = store.rateForCustomer(customer.id, p.id);
        final item = OrderLineItem(
          productId: p.id,
          productName: p.name,
          sku: p.sku,
          qty: qty,
          rate: rate,
        );
        selectedItems.add(item);
        cartTotal += item.lineTotal;
        cartPieces += qty;
      }
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            children: [
              SectionHeader(title: s.visorCatalog),
              TextField(
                decoration: InputDecoration(
                  hintText: s.searchProductHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    final active = cat == _category;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: active,
                        selectedColor: AppTheme.customerBrand.withValues(alpha: 0.14),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: active
                              ? AppTheme.customerDark
                              : AppTheme.inkSecondary,
                        ),
                        onSelected: (_) => setState(() => _category = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              if (visibleProducts.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  message: 'No visors match your search.',
                )
              else
                ...visibleProducts.map((p) {
                  final rate = store.rateForCustomer(customer.id, p.id);
                  final qty = int.tryParse(_qtyCtrl(p.id).text.trim()) ?? 0;

                  return SurfaceCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    borderColor: qty > 0 ? AppTheme.customerBrand : AppTheme.border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            VisorProductImage(
                              product: p,
                              width: 74,
                              height: 74,
                              borderRadius: 14,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.canvas,
                                          borderRadius: BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          p.category.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.inkSecondary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        p.sku,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  if (p.description.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      p.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${formatInr(rate)} / ${p.unit}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.customerBrand,
                                    ),
                                  ),
                                  Text(
                                    p.isLowStock
                                        ? 'Limited stock (${p.stockQty})'
                                        : 'In stock (${p.stockQty} pcs)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.isLowStock
                                          ? AppTheme.amber
                                          : AppTheme.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () => _bumpQty(p.id, 50),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FF),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '+50',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.customerBrand,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 68,
                              child: TextField(
                                controller: _qtyCtrl(p.id),
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                decoration: const InputDecoration(
                                  hintText: '0',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 9,
                                  ),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 6),
              TextField(
                controller: _orderNotesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Order / Packing Notes (optional)',
                  prefixIcon: Icon(Icons.note_alt_outlined, size: 18),
                ),
              ),
            ],
          ),
        ),
        if (selectedItems.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.customerBrand,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: () {
                final ord = store.placeOrder(
                  customerId: customer.id,
                  items: selectedItems,
                  notes: _orderNotesCtrl.text.trim(),
                );
                for (final c in _qtyCtrls.values) {
                  c.clear();
                }
                _orderNotesCtrl.clear();
                setState(() => _index = 1);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Order ${ord.orderNumber} placed!')),
                );
              },
              icon: const Icon(Icons.shopping_bag_outlined, size: 19),
              label: Text('Place Order Â· $cartPieces pcs (${formatInr(cartTotal)})'),
            ),
          ),
      ],
    );
  }

  Widget _buildMyOrdersTab(
    BuildContext context,
    AppStore store,
    AppUser customer,
    List<FactoryOrder> orders,
  ) {
    if (orders.isEmpty) {
      return const EmptyState(
        icon: Icons.shopping_bag_outlined,
        message: 'No orders yet. Pick visors from Catalog!',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        const SectionHeader(title: 'Active & Previous Orders'),
        ...orders.map(
          (order) => SurfaceCard(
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
                          Text(
                            order.orderNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            formatDate(order.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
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
                ...order.items.map(
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            i.productName,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${i.qty} Ã— ${formatInr(i.rate)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (order.dispatchInfo.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Dispatch: ${order.dispatchInfo}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      formatInr(order.totalAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        if (order.canRequestChange)
                          TextButton.icon(
                            onPressed: () =>
                                _showChangeRequestDialog(context, store, customer, order),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            label: const Text('Change'),
                          ),
                        TextButton.icon(
                          onPressed: () {
                            store.placeOrder(
                              customerId: customer.id,
                              items: order.items,
                              notes: 'Reorder of ${order.orderNumber}',
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Reordered!')),
                            );
                          },
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.replay_rounded, size: 16),
                          label: const Text('Reorder'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBillsAndLedgerTab(
    BuildContext context,
    List<InvoiceBill> bills,
    LedgerSummary summary,
    List<LedgerRowWithBalance> ledgerRows,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        LedgerSummaryBanner(
          eyebrow: 'BALANCE PAYABLE',
          chargedLabel: 'Billed',
          paidLabel: 'Paid',
          summary: summary,
          accentColor: AppTheme.customerDark,
          secondaryColor: AppTheme.customerBrand,
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Sales Invoices'),
        if (bills.isEmpty)
          const SurfaceCard(child: Text('No invoices yet.'))
        else
          ...bills.map(
            (bill) => SurfaceCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => _openBillPreview(context, bill),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppTheme.customerBrand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bill.billNumber,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${formatDate(bill.createdAt)} Â· ${bill.totalPieces} pcs Â· Tap to view',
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
        const SizedBox(height: 20),
        const SectionHeader(title: 'General Ledger Statement (Read-Only)'),
        ErpLedgerTable(
          rows: ledgerRows,
          plusLabel: '+ Invoice / Bill',
          minusLabel: 'âˆ’ Payment Paid',
        ),
      ],
    );
  }

  void _showChangeRequestDialog(
    BuildContext context,
    AppStore store,
    AppUser customer,
    FactoryOrder order,
  ) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Change Request â€” ${order.orderNumber}'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'What would you like to change?',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              store.submitChangeRequest(
                orderId: order.id,
                customerId: customer.id,
                requestedChange: ctrl.text,
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Change request sent to Owner.')),
              );
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }

  void _openBillPreview(BuildContext context, InvoiceBill bill) {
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
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.customerBrand,
                    ),
                    onPressed: () => shareBillAsPng(
                      context: context,
                      boundaryKey: shareKey,
                      billNumber: bill.billNumber,
                    ),
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('Save / Share PNG'),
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
