import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/searchable_dropdown.dart';
import '../../widgets/visor_product_image.dart';

/// Simple, fast Customer Rates editor designed for 70-80+ products:
/// 1. Search & pick a Customer
/// 2. Search & pick a Product
/// 3. Enter the custom rate & tap Save Rate
/// Shows only overridden custom rates below (no endless 80-row scrolling!).
class CustomerRatesScreen extends StatefulWidget {
  const CustomerRatesScreen({super.key, this.initialCustomerId});

  final String? initialCustomerId;

  @override
  State<CustomerRatesScreen> createState() => _CustomerRatesScreenState();
}

class _CustomerRatesScreenState extends State<CustomerRatesScreen> {
  String? _customerId;
  VisorProduct? _selectedProduct;
  final TextEditingController _rateCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _customerId = widget.initialCustomerId;
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  void _pickProduct(AppStore store, String customerId, VisorProduct product) {
    setState(() {
      _selectedProduct = product;
      _rateCtrl.text =
          store.rateForCustomer(customerId, product.id).toStringAsFixed(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final customers = store.customers;

    if (customers.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Customer Rates')),
        body: const EmptyState(
          icon: Icons.storefront_outlined,
          message: 'No customers yet. Customers join via Google Login.',
        ),
      );
    }

    _customerId ??= customers.first.id;
    final customer = store.userById(_customerId!) ?? customers.first;
    final customProducts = store.customRatedProductsForCustomer(customer.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Rates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Set a Custom Rate (3 Taps)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 12),
                SearchableDropdownField<AppUser>(
                  label: '1. Select Customer',
                  items: customers,
                  value: customer,
                  searchHint: 'Search customer name or phone...',
                  prefixIcon: Icons.storefront_outlined,
                  itemTitle: (c) => c.name.isEmpty ? c.email : c.name,
                  itemSubtitle: (c) => c.phone,
                  onChanged: (c) {
                    setState(() {
                      _customerId = c.id;
                      if (_selectedProduct != null) {
                        _rateCtrl.text = store
                            .rateForCustomer(c.id, _selectedProduct!.id)
                            .toStringAsFixed(0);
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                SearchableDropdownField<VisorProduct>(
                  label: '2. Search & Select Product',
                  items: store.products,
                  value: _selectedProduct,
                  searchHint: 'Search from ${store.products.length} products (name / SKU)...',
                  prefixIcon: Icons.shield_outlined,
                  itemTitle: (p) => p.name,
                  itemSubtitle: (p) {
                    final r = store.rateForCustomer(customer.id, p.id);
                    final tag = r != p.defaultRate ? 'Custom' : 'Default';
                    return '${p.sku} · ${formatInr(r)}/pc ($tag)';
                  },
                  onChanged: (p) => _pickProduct(store, customer.id, p),
                ),
                if (_selectedProduct != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.canvas,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        VisorProductImage(
                          product: _selectedProduct!,
                          width: 48,
                          height: 48,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedProduct!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                'Default rate: ${formatInr(_selectedProduct!.defaultRate)} / ${_selectedProduct!.unit}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _rateCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: '3. Custom Rate',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () {
                          final val = double.tryParse(_rateCtrl.text.trim()) ?? 0;
                          if (val <= 0) return;
                          final p = _selectedProduct!;
                          store.setSingleCustomerRate(customer.id, p.id, val);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${customer.name}: ${p.name} set to ${formatInr(val)}/pc',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Save Rate'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Active Custom Rates (${customProducts.length})',
          ),
          if (customProducts.isEmpty)
            SurfaceCard(
              child: Text(
                '${customer.name} currently uses default rates for all products.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.inkSecondary,
                ),
              ),
            )
          else
            ...customProducts.map((p) {
              final customRate = store.rateForCustomer(customer.id, p.id);
              return SurfaceCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => _pickProduct(store, customer.id, p),
                child: Row(
                  children: [
                    VisorProductImage(
                      product: p,
                      width: 42,
                      height: 42,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            'Default ${formatInr(p.defaultRate)} → Custom ${formatInr(customRate)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.ownerAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Reset to default',
                      icon: const Icon(Icons.restart_alt_rounded, size: 19),
                      onPressed: () =>
                          store.resetSingleCustomerRate(customer.id, p.id),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
