import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../state/core_providers.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/pressable_scale.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _submitted = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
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
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
          );
      TextInput.finishAutofillContext();
      if (!mounted) return;
      showAppSnackBar(context, 'Password updated.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          title: const Text('Change password'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              FadeSlideIn(
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  borderRadius: AppRadius.panel,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Update your password',
                              style: AppTextStyles.tileTitle,
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Use at least 10 characters. Changes apply on your next sign-in.',
                              style: AppTextStyles.small,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FadeSlideIn(
                delay: AppMotion.staggerFor(1),
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  borderRadius: AppRadius.hero,
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _submitted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _currentController,
                            obscureText: _hideCurrent,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.password],
                            decoration: InputDecoration(
                              labelText: 'Current password',
                              hintText: '••••••••••',
                              prefixIcon: const Icon(
                                Icons.key_outlined,
                                color: AppColors.muted,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _hideCurrent
                                    ? 'Show current password'
                                    : 'Hide current password',
                                onPressed: () => setState(
                                  () => _hideCurrent = !_hideCurrent,
                                ),
                                icon: Icon(
                                  _hideCurrent
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            validator: (v) => (v == null || v.isEmpty)
                                ? 'Enter your current password'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _newController,
                            obscureText: _hideNew,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            onChanged: (_) {
                              if (_submitted) {
                                _formKey.currentState?.validate();
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'New password',
                              hintText: 'Minimum 10 characters',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.muted,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _hideNew
                                    ? 'Show new password'
                                    : 'Hide new password',
                                onPressed: () =>
                                    setState(() => _hideNew = !_hideNew),
                                icon: Icon(
                                  _hideNew
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.length < 10) {
                                return 'Use at least 10 characters';
                              }
                              if (v == _currentController.text) {
                                return 'Choose a different password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _newController,
                            builder: (context, value, _) {
                              final met = value.text.length >= 10;
                              return Row(
                                children: [
                                  Icon(
                                    met
                                        ? Icons.check_circle_rounded
                                        : Icons.info_outline_rounded,
                                    size: 14,
                                    color: met
                                        ? AppColors.green
                                        : AppColors.muted,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'At least 10 characters required',
                                      style: AppTextStyles.small.copyWith(
                                        color: met
                                            ? AppColors.green
                                            : AppColors.muted,
                                        fontWeight: met
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _confirmController,
                            obscureText: _hideConfirm,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) => _busy ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: 'Confirm new password',
                              hintText: 'Re-enter your new password',
                              prefixIcon: const Icon(
                                Icons.lock_reset_rounded,
                                color: AppColors.muted,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _hideConfirm
                                    ? 'Show confirm new password'
                                    : 'Hide confirm new password',
                                onPressed: () => setState(
                                  () => _hideConfirm = !_hideConfirm,
                                ),
                                icon: Icon(
                                  _hideConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Confirm your new password';
                              }
                              if (v != _newController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorSurface,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                                border: Border.all(
                                  color: AppColors.errorBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: AppColors.errorText,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: AppTextStyles.errorInline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          PressableScale(
                            scaleOnly: true,
                            haptic: true,
                            child: SizedBox(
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
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Update password',
                                          key: ValueKey('idle'),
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
            ],
          ),
        ),
      ),
    );
  }
}
