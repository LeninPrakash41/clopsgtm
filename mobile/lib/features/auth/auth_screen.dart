import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../state/session_provider.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/fade_through_switcher.dart';
import '../shared/widgets/pressable_scale.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _name = TextEditingController();
  final _org = TextEditingController();
  final _website = TextEditingController();

  late bool _creating;
  bool _busy = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _creating = ref.read(authInitialCreatingProvider);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _name.dispose();
    _org.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final controller = ref.read(sessionProvider.notifier);
      if (_creating) {
        await controller.register(
          fullName: _name.text.trim(),
          organizationName: _org.text.trim(),
          websiteUrl: _website.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        await controller.signIn(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      TextInput.finishAutofillContext();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setMode(bool creating) {
    if (_creating == creating || _busy) return;
    setState(() {
      _creating = creating;
      _error = null;
      _submitted = false;
      _hideConfirmPassword = true;
      if (!creating) _confirmPassword.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final switchDuration = reduce ? Duration.zero : AppMotion.normal;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _AuthBackground(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - AppSpacing.xl * 2)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FadeSlideIn(
                              offsetY: -8,
                              child: Center(child: BrandMark()),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 50),
                              child: FadeThroughSwitcher(
                                child: SizedBox(
                                  key: ValueKey(_creating),
                                  width: double.infinity,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        _creating
                                            ? 'Build your GTM plan.'
                                            : 'Welcome back.',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.displayTitle,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        _creating
                                            ? 'A clear path from market insight to launch.'
                                            : 'Your go-to-market workspace is ready.',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.bodyLead,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 110),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.hero,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.shadow,
                                      blurRadius: 24,
                                      offset: Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: AutofillGroup(
                                  child: Form(
                                    key: _formKey,
                                    autovalidateMode: _submitted
                                        ? AutovalidateMode.onUserInteraction
                                        : AutovalidateMode.disabled,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        AnimatedSize(
                                          duration: switchDuration,
                                          curve: AppMotion.standard,
                                          alignment: Alignment.topCenter,
                                          child: _creating
                                              ? _RegisterFields(
                                                  name: _name,
                                                  org: _org,
                                                  website: _website,
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                        TextFormField(
                                          controller: _email,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          autofillHints: const [
                                            AutofillHints.email,
                                          ],
                                          decoration: const InputDecoration(
                                            labelText: 'Work email',
                                            hintText: 'you@company.com',
                                            prefixIcon: Icon(
                                              Icons.mail_outline_rounded,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                          validator: (v) {
                                            final value = v?.trim() ?? '';
                                            if (value.isEmpty ||
                                                !value.contains('@') ||
                                                !value.contains('.')) {
                                              return 'Enter a valid email';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        TextFormField(
                                          controller: _password,
                                          obscureText: _hidePassword,
                                          textInputAction: _creating
                                              ? TextInputAction.next
                                              : TextInputAction.done,
                                          autofillHints: _creating
                                              ? const [
                                                  AutofillHints.newPassword,
                                                ]
                                              : const [AutofillHints.password],
                                          onChanged: (_) {
                                            if (_submitted && _creating) {
                                              _formKey.currentState?.validate();
                                            }
                                          },
                                          onFieldSubmitted: _creating
                                              ? null
                                              : (_) => _busy ? null : _submit(),
                                          decoration: InputDecoration(
                                            labelText: 'Password',
                                            hintText: _creating
                                                ? 'Minimum 10 characters'
                                                : '••••••••••',
                                            prefixIcon: const Icon(
                                              Icons.lock_outline_rounded,
                                              color: AppColors.muted,
                                            ),
                                            suffixIcon: IconButton(
                                              tooltip: _hidePassword
                                                  ? 'Show password'
                                                  : 'Hide password',
                                              onPressed: () => setState(
                                                () => _hidePassword =
                                                    !_hidePassword,
                                              ),
                                              icon: Icon(
                                                _hidePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                          .visibility_off_outlined,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ),
                                          validator: (v) =>
                                              (v == null ||
                                                  v.length <
                                                      (_creating ? 10 : 1))
                                              ? (_creating
                                                    ? 'Use at least 10 characters'
                                                    : 'Enter your password')
                                              : null,
                                        ),
                                        AnimatedSize(
                                          duration: switchDuration,
                                          curve: AppMotion.standard,
                                          alignment: Alignment.topCenter,
                                          child: _creating
                                              ? Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            top: AppSpacing.sm,
                                                          ),
                                                      child: ValueListenableBuilder(
                                                        valueListenable:
                                                            _password,
                                                        builder: (context, value, _) {
                                                          return _PasswordStrengthHint(
                                                            met:
                                                                value
                                                                    .text
                                                                    .length >=
                                                                10,
                                                          );
                                                        },
                                                      ),
                                                    ),
                                                    const SizedBox(
                                                      height: AppSpacing.md,
                                                    ),
                                                    TextFormField(
                                                      controller:
                                                          _confirmPassword,
                                                      obscureText:
                                                          _hideConfirmPassword,
                                                      textInputAction:
                                                          TextInputAction.done,
                                                      autofillHints: const [
                                                        AutofillHints
                                                            .newPassword,
                                                      ],
                                                      onFieldSubmitted: (_) =>
                                                          _busy
                                                          ? null
                                                          : _submit(),
                                                      decoration: InputDecoration(
                                                        labelText:
                                                            'Confirm password',
                                                        hintText:
                                                            'Re-enter your password',
                                                        prefixIcon: const Icon(
                                                          Icons
                                                              .lock_reset_rounded,
                                                          color:
                                                              AppColors.muted,
                                                        ),
                                                        suffixIcon: IconButton(
                                                          tooltip:
                                                              _hideConfirmPassword
                                                              ? 'Show confirm password'
                                                              : 'Hide confirm password',
                                                          onPressed: () => setState(
                                                            () =>
                                                                _hideConfirmPassword =
                                                                    !_hideConfirmPassword,
                                                          ),
                                                          icon: Icon(
                                                            _hideConfirmPassword
                                                                ? Icons
                                                                      .visibility_outlined
                                                                : Icons
                                                                      .visibility_off_outlined,
                                                            color:
                                                                AppColors.muted,
                                                          ),
                                                        ),
                                                      ),
                                                      validator: (v) {
                                                        if (!_creating) {
                                                          return null;
                                                        }
                                                        if (v == null ||
                                                            v.isEmpty) {
                                                          return 'Confirm your password';
                                                        }
                                                        if (v !=
                                                            _password.text) {
                                                          return 'Passwords do not match';
                                                        }
                                                        return null;
                                                      },
                                                    ),
                                                  ],
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                        AnimatedSwitcher(
                                          duration: switchDuration,
                                          child: _error != null
                                              ? _ErrorBanner(
                                                  key: ValueKey(_error),
                                                  message: _error!,
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                        const SizedBox(height: AppSpacing.xl),
                                        PressableScale(
                                          scaleOnly: true,
                                          haptic: true,
                                          child: SizedBox(
                                            width: double.infinity,
                                            height: 52,
                                            child: FilledButton(
                                              onPressed: _busy ? null : _submit,
                                              child: AnimatedSwitcher(
                                                duration: reduce
                                                    ? Duration.zero
                                                    : AppMotion.fast,
                                                child: _busy
                                                    ? const SizedBox(
                                                        key: ValueKey('busy'),
                                                        height: 20,
                                                        width: 20,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                      )
                                                    : FittedBox(
                                                        key: ValueKey(
                                                          'label-$_creating',
                                                        ),
                                                        fit: BoxFit.scaleDown,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              _creating
                                                                  ? 'Create free workspace'
                                                                  : 'Sign in',
                                                            ),
                                                            const SizedBox(
                                                              width:
                                                                  AppSpacing.sm,
                                                            ),
                                                            const Icon(
                                                              Icons
                                                                  .arrow_forward_rounded,
                                                              size: 18,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 170),
                              child: Column(
                                children: [
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _setMode(!_creating),
                                    child: Text(
                                      _creating
                                          ? 'Already have an account? Sign in'
                                          : 'New to Clops GTM? Create a free account',
                                      style: const TextStyle(
                                        color: AppColors.green,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  const Text(
                                    'One focused next step at a time.',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.surface,
                AppColors.canvas,
                AppColors.splashBottom,
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -90,
          right: -70,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.green.withValues(alpha: 0.1),
                  AppColors.green.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          left: -70,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.workflowIcon.withValues(alpha: 0.08),
                  AppColors.workflowIcon.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RegisterFields extends StatelessWidget {
  const _RegisterFields({
    required this.name,
    required this.org,
    required this.website,
  });

  final TextEditingController name;
  final TextEditingController org;
  final TextEditingController website;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: name,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(
            labelText: 'Your name',
            hintText: 'Priya Nair',
            prefixIcon: Icon(
              Icons.person_outline_rounded,
              color: AppColors.muted,
            ),
          ),
          validator: (v) =>
              (v == null || v.trim().length < 2) ? 'Enter your name' : null,
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: org,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.organizationName],
          decoration: const InputDecoration(
            labelText: 'Organization',
            hintText: 'Acme Labs',
            prefixIcon: Icon(Icons.business_outlined, color: AppColors.muted),
          ),
          validator: (v) => (v == null || v.trim().length < 2)
              ? 'Enter your organization'
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: website,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.url],
          decoration: const InputDecoration(
            labelText: 'Company website',
            hintText: 'yourcompany.com',
            prefixIcon: Icon(Icons.language_rounded, color: AppColors.muted),
          ),
          validator: (v) =>
              (v == null || v.trim().length < 4) ? 'Enter your website' : null,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _PasswordStrengthHint extends StatelessWidget {
  const _PasswordStrengthHint({required this.met});

  final bool met;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          size: 14,
          color: met ? AppColors.green : AppColors.muted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Use at least 10 characters for workspace security',
            style: AppTextStyles.small.copyWith(
              color: met ? AppColors.green : AppColors.muted,
              fontWeight: met ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.errorBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.errorText,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTextStyles.errorInline)),
        ],
      ),
    );
  }
}
