import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/core/widgets/app_screen_header.dart';

/// Ahmed's header rule (2026-12-29; far-end icon removed
/// 2026-12-31): every screen header is ONE row — back button
/// at the start edge (right in Arabic RTL) and the title
/// centred, with NO icon at the far end (left) edge. Never a
/// back row above a title row.
void main() {
  Future<void> pumpHeader(
    WidgetTester tester,
    AppScreenHeader header, {
    double width = 360,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(appBar: header, body: const SizedBox()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final title = find.byKey(const ValueKey('app-screen-header-title'));
  final back = find.byKey(const ValueKey('app-screen-header-back'));
  final icon = find.byKey(const ValueKey('app-screen-header-icon'));

  testWidgets('pushed screen: back right, title centred, no '
      'far-left icon, all in one row', (tester) async {
    await pumpHeader(tester, const AppScreenHeader(title: 'تفاصيل الرحلة'));

    final titleCentre = tester.getCenter(title);
    final backCentre = tester.getCenter(back);

    // Title geometrically centred on the 360-wide screen.
    expect(titleCentre.dx, closeTo(180, 1));
    // Back at the start edge (right in RTL); nothing at the
    // far end edge (left in RTL).
    expect(backCentre.dx, greaterThan(titleCentre.dx));
    expect(backCentre.dx, greaterThan(300));
    expect(icon, findsNothing);
    // One row: same vertical centre, header height is one bar.
    expect(backCentre.dy, closeTo(titleCentre.dy, 1));
    expect(tester.getSize(find.byType(AppScreenHeader)).height, 64);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab screen: no back button, title still centred', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      const AppScreenHeader(title: 'حسابي', showBack: false),
    );

    expect(back, findsNothing);
    expect(tester.getCenter(title).dx, closeTo(180, 1));
    expect(icon, findsNothing);
  });

  testWidgets('functional actions sit at the end edge and '
      'the title stays centred', (tester) async {
    await pumpHeader(
      tester,
      AppScreenHeader(
        title: 'الإشعارات',
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: () {},
          ),
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            icon: const Icon(Icons.done_all),
            onPressed: () {},
          ),
        ],
      ),
    );

    expect(icon, findsNothing);
    expect(find.byTooltip('تحديث'), findsOneWidget);
    expect(find.byTooltip('تحديد الكل كمقروء'), findsOneWidget);
    // Actions sit at the end edge (left in RTL).
    expect(tester.getCenter(find.byTooltip('تحديث')).dx, lessThan(180));
    expect(tester.getCenter(title).dx, closeTo(180, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow width: back + centred title, no icon', (tester) async {
    await pumpHeader(
      tester,
      const AppScreenHeader(title: 'التحقق من الشحنات'),
      width: 320,
    );

    expect(icon, findsNothing);
    expect(back, findsOneWidget);
    expect(tester.getCenter(title).dx, closeTo(160, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('back button pops the pushed screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Directionality(
                      textDirection: TextDirection.rtl,
                      child: Scaffold(
                        appBar: AppScreenHeader(title: 'تفاصيل الرحلة'),
                        body: SizedBox(),
                      ),
                    ),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الرحلة'), findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الرحلة'), findsNothing);
    expect(find.text('افتح'), findsOneWidget);
  });

  test('every screen header in lib goes through AppScreenHeader', () {
    final offenders = <String>[];
    var headers = 0;
    // Screens with no header bar by design: login (logo + centred
    // title + form), the trip-success confirmation (centred
    // message + إنهاء, no back), and the entry splash in app.dart.
    const noHeaderBar = {
      'lib/features/auth/presentation/screens/login_screen.dart',
      'lib/features/home/presentation/screens/trip_success_screen.dart',
      // Home tab: greeting row (name right, bell left) like
      // the customer app, no header bar.
      'lib/features/home/presentation/screens/home_screen.dart',
      'lib/app.dart',
    };
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (source.contains('AppBar(')) {
        offenders.add('${entity.path}: raw AppBar');
      }
      headers += 'appBar:'.allMatches(source).length;
      final appBars = RegExp(
        r'appBar:\s*(?:const\s+)?(\w+)',
      ).allMatches(source).map((m) => m.group(1));
      for (final kind in appBars) {
        if (kind != 'AppScreenHeader') {
          offenders.add('${entity.path}: appBar is $kind');
        }
      }
      if (source.contains('Scaffold(') &&
          !source.contains('appBar:') &&
          !noHeaderBar.contains(entity.path)) {
        offenders.add('${entity.path}: Scaffold without a header');
      }
    }
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.readAsStringSync().contains('decorativeIcon')) {
        offenders.add('${entity.path}: decorativeIcon');
      }
    }
    expect(offenders, isEmpty);
    // 4 shell tabs (home has the greeting row instead) +
    // notifications + trip details + shipment verification +
    // vehicle form + change/forgot password.
    expect(headers, 10);
  });
}
