import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'apps/customer/customer_app.dart';
import 'core/theme.dart';
import 'data/app_store.dart';
import 'firebase_options.dart';
import 'services/firestore_service.dart';
import 'services/update_service.dart';
import 'widgets/internet_update_gate.dart';

/// Standalone entrypoint for the CUSTOMER mobile app.
/// Build APK: flutter build apk -t lib/main_customer.dart --release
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
        title: 'Vishnu Enterprises — Customer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(AppTheme.customerBrand),
        builder: (context, child) => MobileAppShell(child: child ?? const SizedBox()),
        home: const InternetAndUpdateGate(
          target: AppTarget.customer,
          child: CustomerHomeScreen(),
        ),
      ),
    ),
  );
}
