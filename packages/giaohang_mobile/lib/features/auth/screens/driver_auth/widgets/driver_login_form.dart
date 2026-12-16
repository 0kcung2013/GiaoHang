import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/services/auth_service.dart';
import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import '../../../password_recovery/password_recovery_screen.dart';
import '../../widgets/auth_strings.dart';
import '../driver_auth_strings.dart';
import 'driver_auth_brand.dart';
import 'driver_auth_feedback.dart';
import 'driver_auth_field.dart';

class DriverLoginForm extends StatefulWidget {
  const DriverLoginForm({super.key});

  @override
  State<DriverLoginForm> createState() => _DriverLoginFormState();
}

class _DriverLoginFormState extends State<DriverLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await _authService.signInWithEmail(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      if (!mounted) return;

      final role = await _authService.fetchUserRole();
      if (!mounted) return;

      final route = role == 'driver' ? '/driver-home' : '/unsupported-role';
      context.go(route);
    } on AuthException catch (e) {
      if (!mounted) return;
      String msg;
      if (e.code == 'user_banned') {
        msg = AuthStrings.accountDisabled;
      } else if (e.message.toLowerCase().contains('invalid')) {
        msg = DriverAuthStrings.invalidCredentials;
      } else {
        msg = '${DriverAuthStrings.loginFailed}: ${e.message}';
      }
      setState(() => _errorMessage = msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = DriverAuthStrings.connectionError);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            PasswordRecoveryScreen(initialEmail: _emailCtrl.text.trim()),
      ),
    );
    if (!mounted || email == null) return;
    setState(() {
      _emailCtrl.text = email;
      _passwordCtrl.clear();
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxHeight < 650;
      final gap = compact ? AppSpacing.lg : AppSpacing.xl3;
      return SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 360
                  ? AppSpacing.xl
                  : AppSpacing.xl2,
              vertical: compact ? AppSpacing.md : AppSpacing.xl2,
            ),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DriverAuthBrand(compact: compact),
                    SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
                    DriverAuthHeading(
                      DriverAuthStrings.loginTitle,
                      compact: compact,
                    ),
                    SizedBox(height: gap),
                    DriverAuthField(
                      label: DriverAuthStrings.email,
                      hint: DriverAuthStrings.emailHint,
                      icon: Icons.mail_outline_rounded,
                      controller: _emailCtrl,
                      enabled: !_loading,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      validator: (v) => v == null || v.trim().isEmpty
                          ? DriverAuthStrings.missingEmail
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DriverAuthField(
                      label: DriverAuthStrings.password,
                      hint: DriverAuthStrings.passwordHint,
                      icon: Icons.lock_outline_rounded,
                      controller: _passwordCtrl,
                      password: true,
                      enabled: !_loading,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) => v == null || v.isEmpty
                          ? DriverAuthStrings.missingPassword
                          : null,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      DriverAuthNotice(message: _errorMessage!, error: true),
                    ],

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _loading ? null : _forgotPassword,
                        style: TextButton.styleFrom(
                          foregroundColor: DriverColors.accentInk,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          textStyle: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text(AuthStrings.forgotPassword),
                      ),
                    ),
                    if (!compact) const SizedBox(height: AppSpacing.sm),
                    DriverAuthButton(
                      label: DriverAuthStrings.login,
                      loadingLabel: DriverAuthStrings.loggingIn,
                      loading: _loading,
                      onPressed: _submit,
                    ),
                    SizedBox(height: gap),
                    _RegisterLink(enabled: !_loading),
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

class _RegisterLink extends StatelessWidget {
  const _RegisterLink({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            const Divider(color: SoftMinimalismColors.outline),
            ColoredBox(
              color: DriverColors.bgCard,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  DriverAuthStrings.noAccount,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: enabled ? () => context.go('/register') : null,
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 21),
          label: const Text(
            DriverAuthStrings.register,
            textAlign: TextAlign.center,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: DriverColors.primary,
            minimumSize: const Size.fromHeight(54),
            padding: const EdgeInsets.all(AppSpacing.md),
            side: const BorderSide(
              color: SoftMinimalismColors.outline,
              width: 1.5,
            ),
            textStyle: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
            shape: const RoundedRectangleBorder(borderRadius: DriverRadius.md),
          ),
        ),
      ],
    );
  }
}
