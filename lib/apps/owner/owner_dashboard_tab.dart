import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/visor_product_image.dart';
import 'customer_rates_screen.dart';

class OwnerDashboardTab extends StatelessWidget {
  const OwnerDashboardTab({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = AppStrings.of(context);
    final pendingWork = store.pendingWorkEntries.length;
    final pendingChanges = store.pendingChangeRequests.length;
    final lowStock = store.lowStockProducts;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primaryDark),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.todaysOutput,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${store.totalTodayPieces} pcs',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${store.allOrders.length} orders · ${store.products.length} products · ${lowStock.length} low stock',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.precision_manufacturing_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Direct 1-tap Customer Rates shortcut card (never buried!)
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CustomerRatesScreen(),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.infoBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.price_change_outlined,
                  color: AppTheme.ownerAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.customerRates,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      'Pick customer & product from search dropdown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppTheme.inkMuted),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Easy 1-tap Add Labor & Add Customer access (keeps Ledger clean!)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showAddLaborDialog(context, store),
                icon: const Icon(Icons.engineering_outlined, size: 18),
                label: Text(s.addLabor, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showAddCustomerDialog(context, store),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: Text(s.addCustomer, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _QuickActionPill(
                icon: Icons.receipt_long_rounded,
                label: s.tabBills,
                primary: true,
                onTap: () => onNavigateTab(2),
              ),
              const SizedBox(width: 8),
              _QuickActionPill(
                icon: Icons.add_box_outlined,
                label: s.addProduct,
                onTap: () => _showProductDialog(context, store),
              ),
              const SizedBox(width: 8),
              _QuickActionPill(
                icon: Icons.add_shopping_cart_rounded,
                label: s.tabOrders,
                onTap: () => onNavigateTab(1),
              ),
              const SizedBox(width: 8),
              _QuickActionPill(
                icon: Icons.check_circle_outline_rounded,
                label: 'Work ($pendingWork)',
                onTap: () => onNavigateTab(3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Factory Overview'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.0,
          children: [
            KpiCard(
              label: 'Customer Receivable',
              value: formatInr(store.totalCustomerReceivable),
              subtitle: '${store.customers.length} customers',
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.ownerAccent,
              onTap: () => onNavigateTab(4),
            ),
            KpiCard(
              label: 'Salary Payable',
              value: formatInr(store.totalLaborPayable),
              subtitle: '${store.workers.length} salaried staff',
              icon: Icons.engineering_rounded,
              color: AppTheme.accent,
              onTap: () => onNavigateTab(4),
            ),
            KpiCard(
              label: 'Work Logs',
              value: '$pendingWork',
              subtitle: 'Pending verify',
              icon: Icons.fact_check_rounded,
              color: pendingWork > 0 ? AppTheme.amber : AppTheme.success,
              onTap: () => onNavigateTab(3),
            ),
            KpiCard(
              label: 'Change Requests',
              value: '$pendingChanges',
              subtitle: 'From buyers',
              icon: Icons.edit_note_rounded,
              color: pendingChanges > 0 ? AppTheme.amber : AppTheme.success,
              onTap: () => onNavigateTab(1),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'Products & Catalog (${store.products.length})',
          trailing: TextButton.icon(
            onPressed: () => _showProductDialog(context, store),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Product'),
          ),
        ),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(store.products.length, (i) {
              final p = store.products[i];
              return Column(
                children: [
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    onTap: () => _showProductDialog(context, store, existing: p),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: VisorProductImage(
                      product: p,
                      width: 44,
                      height: 44,
                      borderRadius: 10,
                    ),
                    title: Text(
                      p.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppTheme.ink,
                      ),
                    ),
                    subtitle: Text(
                      '${p.sku} · ${p.category} · Def ${formatInr(p.defaultRate)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.inkMuted),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${p.stockQty} ${p.unit}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: p.isLowStock ? AppTheme.danger : AppTheme.success,
                          ),
                        ),
                        if (p.isLowStock)
                          const Text(
                            'LOW',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.danger,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  void _showAddLaborDialog(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final salaryCtrl = TextEditingController(text: '15000');
    LaborWorkScope scope = LaborWorkScope.cutting;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Salaried Worker'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Worker Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Login Password',
                    hintText: 'Default: firstname123',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: salaryCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monthly Salary',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<LaborWorkScope>(
                  initialValue: scope,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Predefined Work'),
                  items: LaborWorkScope.values
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => scope = v ?? LaborWorkScope.both),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final salary = double.tryParse(salaryCtrl.text.trim()) ?? 0;
                if (nameCtrl.text.trim().isEmpty || salary <= 0) return;
                final err = await store.addWorkerLive(
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  monthlySalary: salary,
                  assignedWork: scope,
                  password: passwordCtrl.text,
                );
                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err)),
                  );
                  return;
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Added ${nameCtrl.text.trim()} (${scope.label}).',
                    ),
                  ),
                );
              },
              child: const Text('Add Worker'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Customer'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Customer / Shop Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Google Email (optional)',
                  hintText: 'customer@gmail.com',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              store.addCustomer(
                name: nameCtrl.text,
                phone: phoneCtrl.text,
                email: emailCtrl.text,
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Added customer ${nameCtrl.text.trim()}.'),
                ),
              );
            },
            child: const Text('Add Customer'),
          ),
        ],
      ),
    );
  }

  void _showProductDialog(
    BuildContext context,
    AppStore store, {
    VisorProduct? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final skuCtrl = TextEditingController(text: existing?.sku ?? '');
    final categoryOptions = <String>[
      ...VisorProduct.categories,
      if (existing != null &&
          existing.category.trim().isNotEmpty &&
          !VisorProduct.categories.contains(existing.category))
        existing.category,
    ];
    String selectedCategory = existing?.category.trim().isNotEmpty == true
        ? existing!.category
        : VisorProduct.categories.first;
    final rateCtrl = TextEditingController(
      text: existing == null ? '' : existing.defaultRate.toStringAsFixed(0),
    );
    final stockCtrl = TextEditingController(
      text: existing == null ? '0' : '${existing.stockQty}',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String pickedImageBase64 = existing?.imageBase64 ?? '';
    final picker = ImagePicker();

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add New Product' : 'Edit Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Local device image picker (no URL needed!)
                Row(
                  children: [
                    VisorBytesPreview(base64Data: pickedImageBase64, size: 68),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                final file = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  maxWidth: 640,
                                  maxHeight: 640,
                                  imageQuality: 78,
                                );
                                if (file == null) return;
                                final bytes = await file.readAsBytes();
                                setDialogState(() {
                                  pickedImageBase64 = base64Encode(bytes);
                                });
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Could not pick image: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.photo_library_outlined, size: 17),
                            label: Text(
                              pickedImageBase64.isEmpty
                                  ? 'Pick Photo'
                                  : 'Change Photo',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          if (pickedImageBase64.isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  setDialogState(() => pickedImageBase64 = ''),
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.danger,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Remove photo',
                                  style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    hintText: 'e.g., Blue Iridium Visor',
                  ),
                ),
                const SizedBox(height: 10),
                if (existing == null) ...[
                  TextField(
                    controller: skuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SKU (optional)',
                      hintText: 'e.g., VSR-BLU-05',
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Product Category',
                    prefixIcon: Icon(Icons.category_outlined, size: 18),
                  ),
                  items: categoryOptions.map((cat) {
                    final desc = VisorProduct.categoryDescriptions[cat];
                    return DropdownMenuItem<String>(
                      value: cat,
                      child: Text(
                        desc == null ? cat : '$cat ($desc)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => selectedCategory = v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Default Rate',
                          prefixText: '₹ ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock Qty'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catalog Description (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final rate = double.tryParse(rateCtrl.text.trim()) ?? 0;
                final stock = int.tryParse(stockCtrl.text.trim()) ?? 0;
                if (name.isEmpty || rate <= 0) return;

                if (existing == null) {
                  store.addProduct(
                    name: name,
                    sku: skuCtrl.text,
                    category: selectedCategory,
                    defaultRate: rate,
                    stockQty: stock,
                    description: descCtrl.text,
                    imageBase64: pickedImageBase64,
                  );
                } else {
                  store.updateProduct(
                    productId: existing.id,
                    name: name,
                    category: selectedCategory,
                    defaultRate: rate,
                    stockQty: stock,
                    description: descCtrl.text,
                    imageBase64: pickedImageBase64,
                  );
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      existing == null
                          ? 'Added "$name" to Catalog, Orders & Bills!'
                          : 'Updated "$name".',
                    ),
                  ),
                );
              },
              child: Text(existing == null ? 'Add Product' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppTheme.ownerAccent : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: primary ? AppTheme.ownerAccent : AppTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: primary ? Colors.white : AppTheme.ink),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : AppTheme.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
