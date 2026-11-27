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

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _org = TextEditingController();
  final _website = TextEditingController();

  bool _creating = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _org.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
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
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _creating = !_creating;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final switchDuration = AppMotion.reduceMotion(context)
        ? Duration.zero
        : AppMotion.normal;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FadeSlideIn(child: BrandMark()),
                  const SizedBox(height: 38),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: AnimatedSwitcher(
                      duration: switchDuration,
                      switchInCurve: AppMotion.standard,
                      child: SizedBox(
                        key: ValueKey(_creating),
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _creating
                                  ? 'Build your GTM plan.'
                                  : 'Welcome back.',
                              style: AppTextStyles.displayTitle,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _creating
                                  ? 'A clear path from market insight to launch.'
                                  : 'Your go-to-market workspace is ready.',
                              style: AppTextStyles.bodyLead,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          AnimatedSize(
                            duration: switchDuration,
                            curve: AppMotion.standard,
                            alignment: Alignment.topCenter,
                            child: _creating
                                ? Column(
                                    children: [
                                      TextFormField(
                                        controller: _name,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          labelText: 'Your name',
                                          prefixIcon: Icon(
                                            Icons.person_outline_rounded,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().length < 2)
                                            ? 'Enter your name'
                                            : null,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      TextFormField(
                                        controller: _org,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          labelText: 'Organization',
                                          prefixIcon: Icon(
                                            Icons.business_outlined,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().length < 2)
                                            ? 'Enter your organization'
                                            : null,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      TextFormField(
                                        controller: _website,
                                        keyboardType: TextInputType.url,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          labelText: 'Company website',
                                          hintText: 'yourcompany.com',
                                          prefixIcon: Icon(
                                            Icons.language_rounded,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().length < 4)
                                            ? 'Enter your website'
                                            : null,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Work email',
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: AppColors.muted,
                              ),
                            ),
                            validator: (v) => (v == null || !v.contains('@'))
                                ? 'Enter a valid email'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _password,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _busy ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.muted,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.length < (_creating ? 10 : 1))
                                ? (_creating
                                      ? 'Use at least 10 characters'
                                      : 'Enter your password')
                                : null,
                          ),
                          AnimatedSwitcher(
                            duration: switchDuration,
                            child: _error != null
                                ? Container(
                                    key: ValueKey(_error),
                                    margin: const EdgeInsets.only(
                                      top: AppSpacing.md,
                                    ),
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
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: AnimatedSwitcher(
                                duration: AppMotion.fast,
                                child: _busy
                                    ? const SizedBox(
                                        key: ValueKey('busy'),
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _creating
                                            ? 'Create free workspace'
                                            : 'Sign in',
                                        key: ValueKey('label-$_creating'),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 180),
                    child: Column(
                      children: [
                        Center(
                          child: TextButton(
                            onPressed: _busy ? null : _toggleMode,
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
                        ),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text(
                            'One focused next step at a time.',
                            style: AppTextStyles.caption,
                          ),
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
    );
  }
}
