import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'apps/customer/customer_app.dart';
import 'apps/labor/labor_app.dart';
import 'apps/owner/owner_app.dart';
import 'core/app_strings.dart';
import 'core/theme.dart';
import 'data/app_store.dart';
import 'firebase_options.dart';
import 'services/firestore_service.dart';
import 'services/update_service.dart';
import 'widgets/common_widgets.dart';
import 'widgets/internet_update_gate.dart';
import 'widgets/language_picker.dart';

/// Unified suite launcher so you can open Owner, Labor, or Customer workspaces
/// sharing live Firebase Firestore data (or local demo data in unit tests).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirestoreService.instance.configurePersistence();
  } catch (e) {
    debugPrint('Firebase init skipped: $e');
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppStore(),
      child: MaterialApp(
        title: 'Vishnu Enterprises',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(AppTheme.primary),
        builder: (context, child) => MobileAppShell(child: child ?? const SizedBox()),
        home: const InternetAndUpdateGate(
          target: AppTarget.suite,
          child: RoleLauncherScreen(),
        ),
      ),
    ),
  );
}

class RoleLauncherScreen extends StatelessWidget {
  const RoleLauncherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vishnu Enterprises'),
        actions: const [LanguageCornerButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primaryDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.factory_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 7, color: Color(0xFF6EE7B7)),
                            SizedBox(width: 5),
                            Text(
                              'Live Suite',
                              style: TextStyle(
                                color: Color(0xFF6EE7B7),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Vishnu Enterprises',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Open any of your 3 connected mobile apps sharing live factory data.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader(title: s.selectWorkspace),
            _AppTile(
              title: s.ownerApp,
              tag: 'ADMIN',
              subtitle: 'Products, Orders, ERPNext Invoices, Salary Staff & Ledgers',
              icon: Icons.admin_panel_settings_rounded,
              color: AppTheme.primary,
              accentBg: const Color(0xFFEEF2FF),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Theme(
                    data: AppTheme.build(AppTheme.primary),
                    child: const OwnerHomeScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Consumer<AppStore>(
              builder: (context, store, _) {
                final worker = store.userById(store.activeLaborId);
                final title = worker == null
                    ? 'Labor App'
                    : 'Labor App (${worker.name})';
                return _AppTile(
                  title: title,
                  tag: 'SALARIED',
                  subtitle: 'Assembly & Cutting logs, monthly salary & +/- ledger',
                  icon: Icons.engineering_rounded,
                  color: AppTheme.accent,
                  accentBg: AppTheme.successBg,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Theme(
                        data: AppTheme.build(AppTheme.accent),
                        child: const LaborHomeScreen(),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Consumer<AppStore>(
              builder: (context, store, _) {
                final customer = store.userById(store.activeCustomerId);
                final title = customer == null
                    ? 'Customer App'
                    : 'Customer App (${customer.name.isEmpty ? "New Buyer" : customer.name})';
                return _AppTile(
                  title: title,
                  tag: 'BUYER',
                  subtitle: 'Google login, full visor catalog, invoices & +/- ledger',
                  icon: Icons.storefront_rounded,
                  color: AppTheme.customerBrand,
                  accentBg: const Color(0xFFF0F9FF),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Theme(
                        data: AppTheme.build(AppTheme.customerBrand),
                        child: const CustomerHomeScreen(),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            Consumer<AppStore>(
              builder: (context, store, _) {
                if (store.isLiveFirebase) {
                  return SurfaceCard(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.successBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.cloud_done_rounded,
                            color: AppTheme.success,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Connected to Live Firebase',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppTheme.ink,
                                ),
                              ),
                              Text(
                                store.ownerAuthenticated
                                    ? 'Signed in as Owner (${store.ownerEmail})'
                                    : store.laborAuthenticated
                                        ? 'Signed in as Worker'
                                        : store.customerAuthenticated
                                            ? 'Signed in as Customer (${store.customerOAuthEmail})'
                                            : 'Project: factory-app-93cf7 · Real-time sync ready',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final validLabor = store.workers.any((w) => w.id == store.activeLaborId)
                    ? store.activeLaborId
                    : (store.workers.isNotEmpty ? store.workers.first.id : null);
                final validCustomer = store.customers.any((c) => c.id == store.activeCustomerId)
                    ? store.activeCustomerId
                    : (store.customers.isNotEmpty ? store.customers.first.id : null);
                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Switch Demo Accounts',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: AppTheme.ink,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              await store.resetDemoData();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Demo data reset.')),
                                );
                              }
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.restart_alt_rounded, size: 16),
                            label: const Text('Reset', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: validLabor,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Labor Account',
                          prefixIcon: Icon(Icons.badge_outlined, size: 18),
                        ),
                        items: store.workers
                            .map((w) => DropdownMenuItem(
                                  value: w.id,
                                  child: Text(w.name, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) store.setActiveLabor(v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: validCustomer,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Customer Account',
                          prefixIcon: Icon(Icons.business_outlined, size: 18),
                        ),
                        items: store.customers
                            .map((c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.name, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) store.setActiveCustomer(v);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.title,
    required this.tag,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.accentBg,
    required this.onTap,
  });

  final String title;
  final String tag;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color accentBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: accentBg,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: color,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.inkSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.canvas,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.arrow_forward_rounded, size: 17, color: color),
          ),
        ],
      ),
    );
  }
}
