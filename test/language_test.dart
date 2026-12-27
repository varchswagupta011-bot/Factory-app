import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visor_factory_app/apps/customer/customer_app.dart';
import 'package:visor_factory_app/apps/labor/labor_app.dart';
import 'package:visor_factory_app/apps/owner/owner_app.dart';
import 'package:visor_factory_app/core/app_strings.dart';
import 'package:visor_factory_app/core/theme.dart';
import 'package:visor_factory_app/data/app_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  Widget wrap(AppStore store, Widget home, Color seed) =>
      ChangeNotifierProvider.value(
        value: store,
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

  test('AppLanguage supports English, Hindi and 6 additional Indian languages', () {
    expect(AppLanguage.values.length, 8);
    expect(AppLanguage.fromCode('hi'), AppLanguage.hi);
    expect(AppLanguage.fromCode('ta'), AppLanguage.ta);
    expect(AppLanguage.fromCode('unknown'), AppLanguage.en);
  });

  testWidgets('Owner login and main app expose corner language switcher and switch to Hindi cleanly',
      (tester) async {
    await setPhoneViewport(tester);
    final store = AppStore(autoLoad: false);
    await tester.pumpWidget(wrap(store, const OwnerHomeScreen(), AppTheme.primary));
    await tester.pumpAndSettle();

    // Inline Hindi / English buttons + corner EN button visible on login
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    // Switch to Hindi right from login
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(store.language, AppLanguage.hi);
    expect(find.text('ओनर लॉगिन'), findsOneWidget);
    expect(find.text('HI'), findsOneWidget);

    // Main Owner app stays in Hindi and exposes corner switcher anytime
    await tester.pumpWidget(
      wrap(store, const OwnerHomeScreen(skipAuthForTest: true), AppTheme.primary),
    );
    await tester.pumpAndSettle();
    expect(find.text('ओनर डैशबोर्ड'), findsOneWidget);
    expect(find.text('HI'), findsOneWidget);

    // Open picker sheet and verify all 8 languages are selectable
    await tester.tap(find.text('HI'));
    await tester.pumpAndSettle();
    expect(find.text('বাংলা'), findsOneWidget);
    expect(find.text('मराठी'), findsOneWidget);
    expect(find.text('ગુજરાતી'), findsOneWidget);
    expect(find.text('ਪੰਜਾਬੀ'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('తెలుగు'), findsOneWidget);

    await tester.tap(find.text('मराठी'));
    await tester.pumpAndSettle();
    expect(store.language, AppLanguage.mr);
  });

  testWidgets('Labor and Customer main apps display corner language switcher without overflow',
      (tester) async {
    await setPhoneViewport(tester);
    final store = AppStore(autoLoad: false);
    await store.setLanguage(AppLanguage.hi);

    await tester.pumpWidget(
      wrap(store, const LaborHomeScreen(skipAuthForTest: true), AppTheme.accent),
    );
    await tester.pumpAndSettle();
    expect(find.text('HI'), findsOneWidget);
    expect(find.text('काम दर्ज'), findsOneWidget);

    await tester.pumpWidget(
      wrap(store, const CustomerHomeScreen(skipAuthForTest: true), AppTheme.customerBrand),
    );
    await tester.pumpAndSettle();
    expect(find.text('HI'), findsOneWidget);
    expect(find.text('वाइज़र कैटलॉग'), findsOneWidget);
  });
}
