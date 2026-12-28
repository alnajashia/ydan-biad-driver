import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../domain/entities/driver_trip.dart';
import '../widgets/home_chrome.dart';

/// Full-screen success for a completed handover, from the designs
/// (استلام الشحنة / تسليم الشحنة): big check, message, a totals
/// card (total weight / shipments count) and «إنهاء».
///
/// After depart the screen also shows the trip OTP prominently:
/// the driver shows this same code to the branch employee /
/// warehouse keeper at the source handover and again at the
/// destination receipt.
class TripSuccessScreen extends StatelessWidget {
  const TripSuccessScreen({
    super.key,
    required this.trip,
    required this.kind,
    this.otpCode,
  });

  final DriverTrip trip;
  final TripSuccessKind kind;

  /// The trip OTP, only for [TripSuccessKind.departed].
  final String? otpCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xl),
              const AppLottie(
                asset: AppLottieAssets.successConfirmation,
                size: 170,
                repeat: false,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                kind.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                kind.subtitle(trip),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              if (kind == TripSuccessKind.departed && otpCode != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                HomeCard(
                  child: Column(
                    children: [
                      Text(
                        trip.isTransfer ? 'رمز التسليم' : 'رمز الرحلة',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          otpCode!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            letterSpacing: 8,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        trip.isTransfer
                            ? 'اعرض هذا الرمز على أمين مخزن فرع الوجهة'
                            : 'اعرض هذا الرمز على أمين مخزن فرع المصدر',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        trip.isTransfer
                            ? 'عند تسليم الشحنات أعطِ هذا الرمز لأمين '
                                  'مخزن فرع الوجهة ليؤكد الاستلام. تبقى '
                                  'الرحلة «قيد الإنجاز» حتى يؤكد، وتجد '
                                  'الرمز أيضاً في تفاصيل الرحلة.'
                            : 'ستعطي نفس الرمز عند استلام الشحنات من '
                                  'أمين مخزن فرع المصدر وعند تسليمها '
                                  'لأمين مخزن فرع الوجهة. تجده أيضاً في '
                                  'الإشعارات.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              HomeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _TotalBox(
                        label: 'الوزن الإجمالي',
                        value: trip.weightText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _TotalBox(
                        label: 'عدد الشحنات',
                        value: '${trip.shipmentsCount}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: 'إنهاء',
                height: 52,
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalBox extends StatelessWidget {
  const _TotalBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(label, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// Which handover a [TripSuccessScreen] celebrates.
enum TripSuccessKind {
  /// After POST /trips/{id}/depart — shipments received from the
  /// warehouse keeper and the trip started.
  departed,

  /// After POST /trips/{id}/arrive — shipments handed over to the
  /// destination branch's warehouse keeper.
  arrived;

  String get title => switch (this) {
    TripSuccessKind.departed => 'بدأت الرحلة بنجاح',
    TripSuccessKind.arrived => 'اكتملت الرحلة بنجاح',
  };

  String subtitle(DriverTrip trip) => switch (this) {
    TripSuccessKind.departed =>
      'تم استلام ${trip.shipmentsText} من أمين مخزن فرع المصدر، '
          'والرحلة ${trip.tripNumber} قيد الإنجاز الآن.',
    TripSuccessKind.arrived =>
      'تم تسليم ${trip.shipmentsText} لأمين مخزن فرع الوجهة بنجاح.',
  };
}
