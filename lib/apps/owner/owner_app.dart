import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../data/app_store.dart';
import '../../widgets/auth_screens.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/language_picker.dart';
import 'owner_bills_tab.dart';
import 'owner_dashboard_tab.dart';
import 'owner_labor_tab.dart';
import 'owner_ledgers_tab.dart';
import 'owner_orders_tab.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key, this.skipAuthForTest = false});

  final bool skipAuthForTest;

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();

    if (!widget.skipAuthForTest && store.isRestoringSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!widget.skipAuthForTest && !store.ownerAuthenticated) {
      return OwnerGoogleLoginScreen(
        onSignIn: (email) => store.signInOwnerWithGoogle(email: email),
        onLiveGoogleSignIn: store.isLiveFirebase
            ? () => store.signInOwnerWithGoogleLive()
            : null,
      );
    }

    final s = AppStrings.of(context);
    final titles = [
      s.ownerDashboard,
      s.ordersAndDispatch,
      s.imageBillMaker,
      s.laborAndApprovals,
      s.ledgersAndRates,
    ];

    final tabs = [
      OwnerDashboardTab(onNavigateTab: (i) => setState(() => _index = i)),
      const OwnerOrdersTab(),
      const OwnerBillsTab(),
      const OwnerLaborTab(),
      const OwnerLedgersTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          const LanguageCornerButton(),
          if (!widget.skipAuthForTest)
            IconButton(
              tooltip: s.signOut,
              icon: const Icon(Icons.logout_rounded, size: 20),
              onPressed: () => store.signOutOwner(),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: s.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_shipping_outlined),
            selectedIcon: const Icon(Icons.local_shipping_rounded),
            label: s.tabOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: s.tabBills,
          ),
          NavigationDestination(
            icon: const Icon(Icons.engineering_outlined),
            selectedIcon: const Icon(Icons.engineering_rounded),
            label: s.tabLabor,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: s.tabLedgers,
          ),
        ],
      ),
    );
  }
}
