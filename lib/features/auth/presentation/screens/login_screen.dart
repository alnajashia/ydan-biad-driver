import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/auth_cubit.dart';
import 'forgot_password_screen.dart';

/// The driver login screen: phone + password against POST /login.
/// Driver accounts are created by the administration — there is no
/// self-registration in this app.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _phoneError;
  String? _passwordError;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    setState(() {
      _phoneError = _phone.text.trim().isEmpty
          ? 'رقم الهاتف مطلوب'
          : (AppValidators.normalizeYemeniPhone(_phone.text) == null
                ? 'أدخل رقم هاتف يمني صحيح (9 أرقام يبدأ بـ 7)'
                : null);
      _passwordError = _password.text.isEmpty ? 'كلمة المرور مطلوبة' : null;
    });
    if (_phoneError != null || _passwordError != null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().login(
      phone: _phone.text.trim(),
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        // Surface server-side field errors through the form validators.
        if (state is AuthUnauthenticated && state.fieldErrors.isNotEmpty) {
          _formKey.currentState?.validate();
        }
      },
      builder: (context, state) {
        final unauthenticated = state is AuthUnauthenticated
            ? state
            : const AuthUnauthenticated();
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: SvgPicture.asset(
                          'assets/images/logo_hands.svg',
                          width: 110,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'تسجيل الدخول',
                        textAlign: TextAlign.center,
                        style: context.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'أدخل بيانات حساب السائق للمتابعة',
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      AppTextField(
                        label: 'رقم الهاتف',
                        controller: _phone,
                        hint: '7XX XXX XXX',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        prefixIcon: Icons.phone_outlined,
                        validator: (_) =>
                            _phoneError ?? unauthenticated.errorFor('phone'),
                        onChanged: (_) {
                          if (_phoneError != null) {
                            setState(() => _phoneError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'كلمة المرور',
                        controller: _password,
                        hint: '••••••••',
                        // Eye toggle comes from AppTextField itself.
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        prefixIcon: Icons.lock_outline,
                        validator: (_) =>
                            _passwordError ??
                            unauthenticated.errorFor('password'),
                        onChanged: (_) {
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: unauthenticated.submitting
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ForgotPasswordScreen(
                                      initialPhone: _phone.text.trim(),
                                    ),
                                  ),
                                ),
                          child: const Text('نسيت كلمة المرور؟'),
                        ),
                      ),
                      if (unauthenticated.error != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: context.colors.errorContainer,
                            borderRadius: AppRadius.borderMd,
                          ),
                          child: Text(
                            unauthenticated.error!,
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: context.colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                      // HTTP 429: the button stays disabled and
                      // grey, counting the backend's wait down
                      // live («حاول بعد X ثانية»), and
                      // re-enables exactly at zero.
                      AppButton(
                        label: unauthenticated.retryBlocked
                            ? ErrorMessages.retryAfter(
                                unauthenticated.retrySecondsLeft,
                              )
                            : 'تسجيل الدخول',
                        height: 52,
                        isLoading: unauthenticated.submitting,
                        onPressed:
                            unauthenticated.submitting ||
                                unauthenticated.retryBlocked
                            ? null
                            : _login,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
