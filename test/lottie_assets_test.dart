import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:ydan_biad_driver/core/widgets/app_lottie.dart';

/// The three brand animations must ship in the bundle, parse as
/// real Lottie compositions, and render through [AppLottie] —
/// including parked on the final frame under reduced motion.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final asset in AppLottieAssets.all) {
    test('$asset is bundled and parses', () async {
      final data = await rootBundle.load(asset);
      final composition = await LottieComposition.fromByteData(data);
      expect(composition.duration, greaterThan(Duration.zero));
      expect(composition.bounds.width, greaterThan(0));
      expect(composition.bounds.height, greaterThan(0));
    });

    testWidgets('$asset renders and animates', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: AppLottie(asset: asset)),
          ),
        ),
      );
      // Asset loading is real async work; let it land, then step
      // through part of the animation.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Lottie), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Dispose the looping controller before the test ends.
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('reduced motion parks on the final frame', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: AppLottie(
                asset: AppLottieAssets.successConfirmation,
                repeat: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(find.byType(Lottie), findsOneWidget);
    expect(tester.takeException(), isNull);
    // No ticker may be left running: settling must not time out.
    await tester.pumpAndSettle();
  });
}
