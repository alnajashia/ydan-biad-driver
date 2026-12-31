import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/network/session_guard.dart';
import 'core/reference/reference_data.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_lottie.dart';
import 'features/auth/auth.dart';
import 'features/home/home.dart';
import 'features/theme/presentation/cubit/theme_cubit.dart';

/// Root widget. Arabic (RTL) is the default locale, matching the
/// product design; English is available as a secondary locale.
/// The theme is the single brand theme from `core/theme`; the
/// theme feature only switches its mode (system / light / dark).
///
/// The auth gate maps the session state to: a splash while the
/// session restores, the login screen when signed out, and the
/// driver shell when signed in.
class YdanBiadApp extends StatelessWidget {
  const YdanBiadApp({super.key});

  /// Lets the session guard pop pushed routes back to the root
  /// gate when the account is suspended mid-session.
  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ThemeCubit>()..load()),
        BlocProvider(
          create: (_) {
            final cubit = sl<AuthCubit>()..appStarted();
            SessionGuard.onAccountSuspended = () async {
              navigatorKey.currentState?.popUntil((route) => route.isFirst);
              await cubit.accountSuspended();
            };
            return cubit;
          },
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return ValueListenableBuilder<int>(
            valueListenable: ReferenceData.revision,
            builder: (context, _, _) => _materialApp(themeMode),
          );
        },
      ),
    );
  }

  Widget _materialApp(ThemeMode themeMode) {
    return MaterialApp(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            navigatorKey: navigatorKey,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: BlocBuilder<AuthCubit, AuthState>(
              builder: (context, state) {
                return switch (state) {
                  // Entry splash while the session restores (this app
                  // has no onboarding flow — driver accounts are
                  // created by the administration).
                  AuthUnknown() => const Scaffold(
                    body: Center(
                      child: AppLottie(
                        asset: AppLottieAssets.onboardingDelivery,
                        size: 220,
                      ),
                    ),
                  ),
                  AuthAuthenticated() => const HomeShell(),
                  AuthUnauthenticated() => const LoginScreen(),
                };
              },
            ),
          );
  }
}
