// Parcels dropdown screenshot (Ahmed, 2027-01-01): driver expands
// a shipment to its parcels — type, item count, weight each.
//   flutter test --dart-define=SCREENSHOTS=true --update-goldens \
//     test/parcels_dropdown_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/domain/entities/driver_trip.dart';
import 'package:ydan_biad_driver/features/home/presentation/widgets/home_chrome.dart';
import 'package:ydan_biad_driver/features/home/presentation/widgets/shipment_parcels_dropdown.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final name in ['Almarai-Regular', 'Almarai-Bold', 'Almarai-ExtraBold']) {
    almarai.addFont(rootBundle.load('assets/fonts/$name.ttf'));
  }
  await almarai.load();
  final icons = File(
    '${Platform.environment['HOME']}/workspace/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(await icons.readAsBytes())));
    await loader.load();
  }
}

void main() {
  if (!_enabled) {
    test('screenshots opt-in', () {}, skip: 'pass SCREENSHOTS=true');
    return;
  }
  setUpAll(_loadFonts);

  testWidgets('shipment parcels dropdown expanded', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 760 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final shipment = TripShipment.fromJson(const {
      'id': 1,
      'tracking_number': 'YB-016KZC',
      'status': 'at_source_branch',
      'total_weight': 22,
      'parcels_count': 2,
      'parcels': [
        {
          'id': 1,
          'type_code': 'documents',
          'description': 'أوراق رسمية',
          'item_count': 3,
          'weight': 2,
        },
        {
          'id': 2,
          'type_code': 'electronics',
          'description': 'هاتف',
          'item_count': 1,
          'weight': 20,
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          appBar: AppBar(title: const Text('التحقق من الشحنات')),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'YB-016KZC',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text('الوزن: ${shipment.weightText}'),
                  ShipmentParcelsDropdown(shipment: shipment),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('الطرود:'));
    await tester.pumpAndSettle();
    expect(find.textContaining('مستندات'), findsOneWidget);
    expect(find.textContaining('إلكترونيات'), findsOneWidget);
    expect(find.textContaining('عدد العناصر: 3'), findsOneWidget);
    // Content description never shows here (Ahmed, 2027-01-01):
    // it can be long and distorts the interface.
    expect(find.textContaining('أوراق رسمية'), findsNothing);
    expect(find.textContaining('هاتف'), findsNothing);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile(
        '../../../../driver-parcels-dropdown-screenshots/1-طرود-الشحنة-قائمة-منسدلة.png',
      ),
    );
  });
}
