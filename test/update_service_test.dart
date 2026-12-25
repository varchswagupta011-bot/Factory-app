import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visor_factory_app/services/update_service.dart';
import 'package:visor_factory_app/widgets/internet_update_gate.dart';

void main() {
  test('UpdateManifest parses GitHub release version.json and selects matching APK', () {
    final manifest = UpdateManifest.fromJson({
      'version': '1.0.1',
      'buildNumber': 5,
      'ownerApkUrl': 'https://example.com/visor-owner.apk',
      'laborApkUrl': 'https://example.com/visor-labor.apk',
      'customerApkUrl': 'https://example.com/visor-customer.apk',
      'notes': 'Bug fixes',
    });

    expect(manifest.version, '1.0.1');
    expect(manifest.buildNumber, 5);
    expect(manifest.apkUrlFor(AppTarget.owner), 'https://example.com/visor-owner.apk');
    expect(manifest.apkUrlFor(AppTarget.labor), 'https://example.com/visor-labor.apk');
    expect(manifest.apkUrlFor(AppTarget.customer), 'https://example.com/visor-customer.apk');
    expect(manifest.notes, 'Bug fixes');
  });

  testWidgets('InternetAndUpdateGate bypasses safely in unit tests', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: InternetAndUpdateGate(
          target: AppTarget.owner,
          bypassForTest: true,
          child: Scaffold(body: Text('App Ready')),
        ),
      ),
    );
    expect(find.text('App Ready'), findsOneWidget);
  });
}
