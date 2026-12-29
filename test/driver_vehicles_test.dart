// Driver's own vehicles (Ahmed, 2026-12-29): many vehicles, all
// may be تعمل at once; لا تعمل = faulty; after adding, only
// الحمولة القصوى and تعمل/لا تعمل may change — plate, type,
// model and year are read-only.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/home.dart';

import 'fakes.dart';

Widget wrapApp(Widget home) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

const working = Vehicle(
  id: 11,
  model: 'Toyota Hilux',
  plateNumber: '111111',
  maxLoadKg: 1200,
  type: VehicleType.hilux,
  typeCode: 'hilux',
  typeLabel: 'هيلوكس',
  year: 2021,
  status: VehicleStatus.active,
);
const alsoWorking = Vehicle(
  id: 12,
  model: 'Mitsubishi Canter',
  plateNumber: '222222',
  maxLoadKg: 3000,
  type: VehicleType.truck,
  typeCode: 'truck',
  year: 2019,
  status: VehicleStatus.active,
);
const broken = Vehicle(
  id: 13,
  model: 'Toyota Hiace',
  plateNumber: '333333',
  maxLoadKg: 900,
  type: VehicleType.van,
  typeCode: 'van',
  status: VehicleStatus.inactive,
);

void main() {
  late FakeDriverRepository driver;

  setUpAll(() async {
    final fakes = await registerTestDependencies();
    driver = fakes.driver;
  });

  setUp(() {
    driver.vehiclesData = [working, alsoWorking, broken];
    driver.vehiclesFailure = null;
    driver.addVehicleFailure = null;
    driver.updateVehicleFailure = null;
    driver.addedVehicles.clear();
    driver.updatedVehicles.clear();
  });

  Future<VehiclesCubit> pumpVehicles(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final cubit = VehiclesCubit(driver)..load();
    await tester.pumpWidget(
      wrapApp(BlocProvider.value(value: cubit, child: const VehiclesScreen())),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  test('Vehicle.fromJson reads the backend VehicleResource shape', () {
    final vehicle = Vehicle.fromJson({
      'id': 5,
      'user_id': 7,
      'type': 'hilux',
      'type_label': 'هيلوكس',
      'model': 'Toyota Hilux',
      'year': 2021,
      'plate_number': '777777',
      'status': 'maintenance',
      'status_label': 'لا تعمل',
      'max_load_kg': '1500.00',
    });
    expect(vehicle.year, 2021);
    expect(vehicle.displayTypeLabel, 'هيلوكس');
    expect(vehicle.maxLoadKg, 1500);
    // Legacy maintenance is لا تعمل, never a third state.
    expect(vehicle.status, VehicleStatus.inactive);
    expect(vehicle.detailsText, 'هيلوكس • لوحة 777777 • 2021');
  });

  testWidgets('list shows تعمل/لا تعمل, plate, type, year, capacity, '
      'search/filter/count', (tester) async {
    await pumpVehicles(tester);

    expect(find.textContaining('مركباتي المسجلة • 3 مركبات'), findsOneWidget);
    expect(find.text('هيلوكس • لوحة 111111 • 2021'), findsOneWidget);
    expect(find.text('حمولة 1200 كجم'), findsOneWidget);
    // Two vehicles تعمل at once beside one لا تعمل.
    expect(find.text('تعمل (2)'), findsOneWidget);
    expect(find.text('لا تعمل (1)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '333333');
    await tester.pumpAndSettle();
    expect(find.text('Toyota Hiace'), findsOneWidget);
    expect(find.text('Toyota Hilux'), findsNothing);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('لا تعمل (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لا تعمل (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Toyota Hiace'), findsOneWidget);
    expect(find.text('Mitsubishi Canter'), findsNothing);
  });

  testWidgets('toggle sends only the new status, others untouched', (
    tester,
  ) async {
    await pumpVehicles(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(driver.updatedVehicles, hasLength(1));
    expect(driver.updatedVehicles.single.id, 11);
    expect(driver.updatedVehicles.single.status, VehicleStatus.inactive);
    expect(driver.updatedVehicles.single.maxLoadKg, isNull);
    // The second working vehicle still works.
    expect(driver.vehiclesData[1].status, VehicleStatus.active);
  });

  testWidgets('add vehicle form posts type/model/year/plate/status/load', (
    tester,
  ) async {
    driver.vehiclesData = [];
    await pumpVehicles(tester);

    await tester.tap(find.text('إضافة مركبة').first);
    await tester.pumpAndSettle();
    expect(find.text('نوع المركبة'), findsOneWidget);

    // Save is grey until required fields are filled.
    final save = find.widgetWithText(ElevatedButton, 'إضافة المركبة');
    expect(tester.widget<ElevatedButton>(save).onPressed, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Toyota Hilux'); // الموديل
    await tester.enterText(fields.at(1), '2022'); // سنة الصنع
    await tester.enterText(fields.at(2), '444444'); // رقم المركبة
    await tester.enterText(fields.at(3), '1500'); // الحمولة القصوى
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(save).onPressed, isNotNull);

    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(driver.addedVehicles.single, {
      'type': 'truck',
      'model': 'Toyota Hilux',
      'year': 2022,
      'plate_number': '444444',
      'status': 'active',
      'max_load_kg': 1500.0,
    });
    expect(find.text('Toyota Hilux'), findsOneWidget);
  });

  testWidgets('add shows the server plate error under its field', (
    tester,
  ) async {
    driver.addVehicleFailure = const ServerFailure(
      'البيانات غير صحيحة',
      fieldErrors: {
        'plate_number': ['رقم المركبة مستخدم من قبل'],
      },
    );
    await pumpVehicles(tester);
    await tester.tap(find.text('إضافة مركبة').first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Toyota Hilux');
    await tester.enterText(fields.at(2), '111111');
    await tester.enterText(fields.at(3), '1000');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'إضافة المركبة'));
    await tester.pumpAndSettle();

    expect(find.text('رقم المركبة مستخدم من قبل'), findsOneWidget);
  });

  testWidgets('edit shows identity read-only and saves capacity+status only', (
    tester,
  ) async {
    await pumpVehicles(tester);

    await tester.tap(find.text('تعديل').first);
    await tester.pumpAndSettle();

    // Plate/type/model/year visible but not editable fields.
    expect(find.text('111111'), findsOneWidget);
    expect(find.text('هيلوكس'), findsOneWidget);
    expect(find.text('Toyota Hilux'), findsOneWidget);
    expect(find.text('2021'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget); // capacity only

    // Grey until something actually changes.
    final save = find.widgetWithText(ElevatedButton, 'حفظ التعديلات');
    expect(tester.widget<ElevatedButton>(save).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField), '1800');
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(save).onPressed, isNotNull);
    await tester.tap(find.text('لا تعمل'));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(driver.updatedVehicles.single.id, 11);
    expect(driver.updatedVehicles.single.maxLoadKg, 1800);
    expect(driver.updatedVehicles.single.status, VehicleStatus.inactive);
    // Identity untouched in the list.
    expect(find.text('هيلوكس • لوحة 111111 • 2021'), findsOneWidget);
    expect(find.text('حمولة 1800 كجم'), findsOneWidget);
  });
}
