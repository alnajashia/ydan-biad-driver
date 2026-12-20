import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/password_form_widgets.dart';

/// «تغيير كلمة المرور» — the one thing a staff member may change
/// about their own account. Personal data (name, phone, …) is
/// managed by the administration and stays read-only in the
/// profile; this screen only sends the current password plus the
/// new one (with confirmation and eye toggles) to
/// POST /me/password.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.repository});

  /// Test seam; production resolves the repository from DI.
  final AuthRepository? repository;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _submitting = false;

  /// True once the password was saved: the button goes back to
  /// grey (nothing left to save) behind the success dialog.
  bool _saved = false;
  String? _generalError;

  /// Field errors by backend key (current_password / new_password /
  /// new_password_confirmation), from local validation or the server.
  final Map<String, String> _fieldErrors = {};

  AuthRepository get _repository => widget.repository ?? sl<AuthRepository>();

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    // Always rebuild: the save button is grey until every
    // required field is filled, then orange.
    final hadError = _fieldErrors.remove(field) != null;
    setState(() {});
    if (hadError) _formKey.currentState?.validate();
  }

  bool get _canSubmit =>
      !_saved &&
      _currentPassword.text.isNotEmpty &&
      _newPassword.text.isNotEmpty &&
      _confirmPassword.text.isNotEmpty;

  Future<void> _changePassword() async {
    if (_submitting) return;
    final errors = <String, String>{};
    if (_currentPassword.text.isEmpty) {
      errors['current_password'] = 'أدخل كلمة المرور الحالية';
    }
    if (_newPassword.text.isEmpty) {
      errors['new_password'] = 'أدخل كلمة المرور الجديدة';
    } else if (_newPassword.text.length < 8) {
      errors['new_password'] =
          'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل';
    } else if (_newPassword.text == _currentPassword.text) {
      errors['new_password'] = 'كلمة المرور الجديدة يجب أن تختلف عن الحالية';
    }
    if (_confirmPassword.text.isEmpty) {
      errors['new_password_confirmation'] = 'أكّد كلمة المرور الجديدة';
    } else if (_confirmPassword.text != _newPassword.text) {
      errors['new_password_confirmation'] = 'كلمتا المرور غير متطابقتين';
    }
    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors
          ..clear()
          ..addAll(errors);
        _generalError = null;
      });
      _formKey.currentState?.validate();
      return;
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.changePassword(
      currentPassword: _currentPassword.text,
      password: _newPassword.text,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() {
          _submitting = false;
          _fieldErrors
            ..clear()
            ..addEntries(
              failure.fieldErrors.entries
                  .where((e) => e.value.isNotEmpty)
                  .map((e) => MapEntry(e.key, e.value.first)),
            );
          _generalError = _fieldErrors.isEmpty ? failure.message : null;
        });
        _formKey.currentState?.validate();
      },
      (message) async {
        setState(() {
          _submitting = false;
          _saved = true;
        });
        // Not awaited: the submit is done; the modal dialog owns
        // the screen now and the button must not stay in loading.
        unawaited(
          showPasswordSuccessAndPop(
            context,
            title: 'تغيير كلمة المرور',
            message: message ?? 'تم تغيير كلمة المرور بنجاح.',
            okLabel: 'حسناً',
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تغيير كلمة المرور')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'بياناتك الشخصية تديرها الإدارة ولا يمكن تعديلها من التطبيق، لكن يمكنك تغيير كلمة المرور الخاصة بك.',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  label: 'كلمة المرور الحالية',
                  controller: _currentPassword,
                  hint: '••••••••',
                  // AppTextField adds the eye toggle itself.
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.lock_outline,
                  enabled: !_submitting,
                  validator: (_) => _fieldErrors['current_password'],
                  onChanged: (_) => _clearFieldError('current_password'),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'كلمة المرور الجديدة',
                  controller: _newPassword,
                  hint: '••••••••',
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.lock_reset_outlined,
                  enabled: !_submitting,
                  validator: (_) => _fieldErrors['new_password'],
                  onChanged: (_) => _clearFieldError('new_password'),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'تأكيد كلمة المرور الجديدة',
                  controller: _confirmPassword,
                  hint: '••••••••',
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.lock_outline,
                  enabled: !_submitting,
                  validator: (_) => _fieldErrors['new_password_confirmation'],
                  onChanged: (_) =>
                      _clearFieldError('new_password_confirmation'),
                ),
                if (_generalError != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  PasswordMessageBanner(message: _generalError!),
                ],
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: 'حفظ كلمة المرور الجديدة',
                  height: 52,
                  isLoading: _submitting,
                  onPressed: _submitting || !_canSubmit
                      ? null
                      : _changePassword,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
