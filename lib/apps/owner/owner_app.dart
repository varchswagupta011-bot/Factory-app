import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_store.dart';
import '../../widgets/auth_screens.dart';
import '../../widgets/common_widgets.dart';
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

    final titles = [
      'Owner Dashboard',
      'Orders & Dispatch',
      'Image Bill Maker',
      'Labor & Approvals',
      'Ledgers & Rates',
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
          if (!widget.skipAuthForTest)
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded, size: 20),
              onPressed: () => store.signOutOwner(),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping_rounded),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Bills',
          ),
          NavigationDestination(
            icon: Icon(Icons.engineering_outlined),
            selectedIcon: Icon(Icons.engineering_rounded),
            label: 'Labor',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Ledgers',
          ),
        ],
      ),
    );
  }
}
