import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:visor_factory_app/apps/customer/customer_app.dart';
import 'package:visor_factory_app/apps/labor/labor_app.dart';
import 'package:visor_factory_app/apps/owner/customer_rates_screen.dart';
import 'package:visor_factory_app/apps/owner/owner_app.dart';
import 'package:visor_factory_app/core/theme.dart';
import 'package:visor_factory_app/data/app_store.dart';
import 'package:visor_factory_app/main.dart';
import 'package:visor_factory_app/models/models.dart';
import 'package:visor_factory_app/widgets/bill_preview_card.dart';

void main() {
  Widget wrap(Widget home, Color seed) => ChangeNotifierProvider(
        create: (_) => AppStore(autoLoad: false),
        child: MaterialApp(
          theme: AppTheme.build(seed),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.15),
            ),
            child: home,
          ),
        ),
      );

  Future<void> setPhoneViewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('RoleLauncherScreen renders cleanly', (tester) async {
    await setPhoneViewport(tester);
    await tester.pumpWidget(wrap(const RoleLauncherScreen(), AppTheme.primary));
    await tester.pumpAndSettle();
    expect(find.text('Owner App'), findsOneWidget);
    expect(find.textContaining('Labor App'), findsOneWidget);
    expect(find.textContaining('Customer App'), findsOneWidget);
  });

  testWidgets('OwnerHomeScreen requires Google login for admin then renders all 5 tabs', (tester) async {
    await setPhoneViewport(tester);
    await tester.pumpWidget(wrap(const OwnerHomeScreen(), AppTheme.primary));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.textContaining('swatantra.gupta001@gmail.com'), findsWidgets);

    await tester.pumpWidget(
      wrap(const OwnerHomeScreen(skipAuthForTest: true), AppTheme.primary),
    );
    await tester.pumpAndSettle();
    expect(find.text('Owner Dashboard'), findsOneWidget);
    expect(find.text('Add Labor'), findsOneWidget);
    expect(find.text('Add Customer'), findsOneWidget);

    for (final label in ['Orders', 'Bills', 'Labor', 'Ledgers']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Amit Traders'), findsOneWidget);
  });

  testWidgets('LaborHomeScreen requires name+password login then enforces Cutting scope', (tester) async {
    await setPhoneViewport(tester);
    await tester.pumpWidget(wrap(const LaborHomeScreen(), AppTheme.accent));
    await tester.pumpAndSettle();
    expect(find.text('Worker Sign In'), findsOneWidget);
    expect(find.text('Worker Name'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    await tester.pumpWidget(
      wrap(const LaborHomeScreen(skipAuthForTest: true), AppTheme.accent),
    );
    await tester.pumpAndSettle();
    // Ramesh is predefined to Cutting only
    expect(find.text('Cutting'), findsOneWidget);
    expect(find.text('Assembly'), findsNothing);
    expect(find.text('Packing'), findsNothing);
    expect(find.text('Molding'), findsNothing);

    for (final label in ['History', 'My Ledger']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('CustomerHomeScreen shows Google OAuth gate then clean Visor Catalog', (tester) async {
    await setPhoneViewport(tester);
    await tester.pumpWidget(wrap(const CustomerHomeScreen(), AppTheme.customerBrand));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with Google'), findsOneWidget);

    await tester.pumpWidget(
      wrap(const CustomerHomeScreen(skipAuthForTest: true), AppTheme.customerBrand),
    );
    await tester.pumpAndSettle();
    expect(find.text('Visor Catalog'), findsOneWidget);
    expect(find.textContaining('Your Custom Rates'), findsNothing);

    for (final label in ['My Orders', 'Bills']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('ERPNext-style BillPreviewCard renders cleanly', (tester) async {
    await setPhoneViewport(tester);
    final bill = InvoiceBill(
      id: 'b1',
      billNumber: 'INV-2026-0201',
      customerId: 'cust_amit',
      customerName: 'Amit Traders',
      customerPhone: '+91 98765 43210',
      customerEmail: 'amit@gmail.com',
      items: const [
        OrderLineItem(
          productId: 'p_clear',
          productName: 'Clear Visor (Standard)',
          sku: 'VSR-CLR-01',
          qty: 500,
          rate: 42,
        ),
      ],
      createdAt: DateTime(2026, 12, 25),
      previousBalance: 11000,
      linkedOrderNumber: 'ORD-101',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: BillPreviewCard(bill: bill),
          ),
        ),
      ),
    );
    expect(find.text('SALES INVOICE'), findsOneWidget);
    expect(find.text('INV-2026-0201'), findsOneWidget);
  });

  testWidgets('CustomerRatesScreen uses searchable dropdowns and lists overrides only', (tester) async {
    await setPhoneViewport(tester);
    await tester.pumpWidget(wrap(const CustomerRatesScreen(), AppTheme.primary));
    await tester.pumpAndSettle();
    expect(find.text('1. Select Customer'), findsOneWidget);
    expect(find.text('2. Search & Select Product'), findsOneWidget);
    expect(find.textContaining('Active Custom Rates'), findsOneWidget);
  });
}
