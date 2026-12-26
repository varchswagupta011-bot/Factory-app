import 'package:flutter_test/flutter_test.dart';
import 'package:visor_factory_app/data/app_store.dart';
import 'package:visor_factory_app/models/models.dart';

void main() {
  group('AppStore updated factory workflows', () {
    test('uses custom per-customer rates and new products appear for all customers', () {
      final store = AppStore(autoLoad: false);
      expect(store.rateForCustomer('cust_amit', 'p_clear'), 42);
      expect(store.rateForCustomer('cust_sharma', 'p_clear'), 46);

      final added = store.addProduct(
        name: 'Blue Iridium Visor',
        sku: 'VSR-BLU-05',
        category: 'PC Visor',
        defaultRate: 110,
        stockQty: 90,
      );
      expect(store.products.any((p) => p.id == added.id), true);
      expect(store.rateForCustomer('cust_amit', added.id), 110);
      expect(
        store.productCategories,
        containsAll(['All', 'Local Visor', 'PC Visor', 'Fitting', 'Nut', 'Tikli']),
      );
    });

    test('previous balance is NOT added to bill unless Owner explicitly enables it', () {
      final store = AppStore(autoLoad: false);
      final orderCountBefore = store.allOrders.length;
      final beforeDue = store.summaryForParty(PartyType.customer, 'cust_amit').balanceDue;
      expect(beforeDue, 11000);

      // Default: includePreviousBalance = false
      final cleanBill = store.createAndSendImageBill(
        customerId: 'cust_amit',
        items: const [
          OrderLineItem(
            productId: 'p_clear',
            productName: 'Clear Visor (Standard)',
            sku: 'VSR-CLR-01',
            qty: 100,
            rate: 42,
          ),
        ],
      );
      expect(cleanBill.previousBalance, 0);
      expect(cleanBill.grandTotalWithDue, 4200);
      expect(cleanBill.linkedOrderNumber.isNotEmpty, true);
      expect(store.allOrders.length, orderCountBefore + 1);
      expect(store.summaryForParty(PartyType.customer, 'cust_amit').balanceDue, 15200);

      // Explicit opt-in: includePreviousBalance = true
      final withPrevBill = store.createAndSendImageBill(
        customerId: 'cust_amit',
        includePreviousBalance: true,
        items: const [
          OrderLineItem(
            productId: 'p_smoke',
            productName: 'Smoke Tinted Visor',
            sku: 'VSR-SMK-02',
            qty: 10,
            rate: 54,
          ),
        ],
      );
      expect(withPrevBill.previousBalance, 15200);
      expect(withPrevBill.grandTotalWithDue, 15740);

      store.recordCustomerPayment(
        customerId: 'cust_amit',
        amount: 5740,
        mode: PaymentMode.upi,
      );
      expect(store.summaryForParty(PartyType.customer, 'cust_amit').balanceDue, 10000);
    });

    test('labor enforces predefined work scope (Cutting / Assembly / Both) and is salary based', () {
      final store = AppStore(autoLoad: false);
      final beforeDue = store.summaryForParty(PartyType.labor, 'lab_ramesh').balanceDue;
      expect(beforeDue, 10000); // 16000 salary - 6000 advance

      // Ramesh is predefined to Cutting only
      expect(
        () => store.submitWorkEntry(
          laborId: 'lab_ramesh',
          stage: 'Assembly',
          qty: 100,
        ),
        throwsArgumentError,
      );

      // Owner switches Ramesh to Both -> now Assembly works
      store.updateWorkerWorkScope('lab_ramesh', LaborWorkScope.both);
      final entry = store.submitWorkEntry(
        laborId: 'lab_ramesh',
        stage: 'Assembly',
        qty: 200,
        rejectedQty: 5,
      );
      store.reviewWorkEntry(entry.id, true);
      expect(store.summaryForParty(PartyType.labor, 'lab_ramesh').balanceDue, beforeDue);

      // Crediting monthly salary (+) increases balance due.
      store.creditMonthlySalary(
        laborId: 'lab_ramesh',
        amount: 16000,
        monthLabel: 'Jan 2027',
      );
      expect(
        store.summaryForParty(PartyType.labor, 'lab_ramesh').balanceDue,
        beforeDue + 16000,
      );
    });

    test('customer Google OAuth onboarding requires name & phone for new email and signs into existing account', () {
      final store = AppStore(autoLoad: false);
      // Existing Google account skips onboarding
      final existing = store.signInCustomerWithGoogle(email: 'amit.traders@gmail.com');
      expect(existing.id, 'cust_amit');
      expect(existing.profileComplete, true);

      // New Google account requires name & phone
      final user = store.signInCustomerWithGoogle(email: 'brandnew@gmail.com');
      expect(user.profileComplete, false);
      expect(user.authProvider, 'google');

      store.completeCustomerProfile(
        customerId: user.id,
        name: 'Verma Helmets',
        phone: '+91 99999 88888',
      );
      final updated = store.userById(user.id)!;
      expect(updated.profileComplete, true);
      expect(updated.name, 'Verma Helmets');
      expect(updated.phone, '+91 99999 88888');
    });

    test('Owner Google OAuth allows ONLY swatantra.gupta001@gmail.com', () {
      final store = AppStore(autoLoad: false);
      expect(store.ownerAuthenticated, false);
      expect(
        store.signInOwnerWithGoogle(email: 'intruder@gmail.com'),
        isNotNull,
      );
      expect(store.ownerAuthenticated, false);

      expect(
        store.signInOwnerWithGoogle(email: 'swatantra.gupta001@gmail.com'),
        isNull,
      );
      expect(store.ownerAuthenticated, true);
    });

    test('Labor login requires matching worker name and password', () {
      final store = AppStore(autoLoad: false);
      expect(store.laborAuthenticated, false);
      expect(
        store.signInLabor(name: 'Ramesh Kumar', password: 'wrong'),
        isNotNull,
      );
      expect(store.laborAuthenticated, false);

      expect(
        store.signInLabor(name: 'ramesh kumar', password: 'ramesh123'),
        isNull,
      );
      expect(store.laborAuthenticated, true);
      expect(store.activeLaborId, 'lab_ramesh');
    });

    test('customer change request is blocked after dispatch', () {
      final store = AppStore(autoLoad: false);
      expect(
        store.submitChangeRequest(
          orderId: 'ord_103',
          customerId: 'cust_amit',
          requestedChange: 'Add 20 visors',
        ),
        true,
      );
      expect(
        store.submitChangeRequest(
          orderId: 'ord_101',
          customerId: 'cust_amit',
          requestedChange: 'Too late',
        ),
        false,
      );
    });
  });
}
