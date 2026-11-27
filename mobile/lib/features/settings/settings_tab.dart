import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/account.dart';
import '../../data/models/company.dart';
import '../../state/session_provider.dart';
import '../../state/settings_provider.dart';
import '../../state/workspace_provider.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/status_badge.dart';
import '../shared/widgets/user_avatar.dart';
import 'widgets/openai_key_dialog.dart';
import 'widgets/setting_row.dart';

class SettingsTab extends ConsumerStatefulWidget {
  const SettingsTab({super.key});

  @override
  ConsumerState<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<SettingsTab> {
  bool _savingKey = false;

  Future<void> _addOpenAiKey() async {
    final secret = await OpenAiKeyDialog.show(context);
    if (secret == null || secret.isEmpty || !mounted) return;

    setState(() => _savingKey = true);
    try {
      await ref.read(apiKeysProvider.notifier).connectOpenAi(secret);
      if (mounted) showAppSnackBar(context, 'OpenAI connected securely.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    } finally {
      if (mounted) setState(() => _savingKey = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Account? account = ref.watch(sessionProvider).value;
    final Company? company = ref.watch(workspaceProvider).value?.selectedCompany;
    final keysAsync = ref.watch(apiKeysProvider);

    final fullName = account?.user.fullName ?? 'Founder';
    final email = account?.user.email ?? '';
    final orgName =
        account?.organization?.name ?? company?.name ?? 'Your organization';
    final planName = Formatters.titleCase(
      account?.subscription?.planCode ?? 'free',
    );
    final website = company?.websiteUrl.isNotEmpty == true
        ? company!.websiteUrl
        : 'Not set';

    final hasOpenAi =
        keysAsync.value?.any((k) => k.provider == 'openai') ?? false;
    final loadingKeys = keysAsync.isLoading;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          30,
        ),
        children: [
          const FadeSlideIn(
            child: Align(
              alignment: Alignment.centerLeft,
              child: BrandMark(compact: true),
            ),
          ),
          const SizedBox(height: 30),
          FadeSlideIn(
            delay: AppMotion.staggerFor(1),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settings', style: AppTextStyles.pageTitle),
                SizedBox(height: 6),
                Text(
                  'Your account and workspace details.',
                  style: AppTextStyles.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FadeSlideIn(
            delay: AppMotion.staggerFor(2),
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(18),
              borderRadius: AppRadius.panel,
              child: Row(
                children: [
                  UserAvatar(name: fullName),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: AppTextStyles.tileTitle.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(email, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: Formatters.titleCase(account?.role ?? 'member'),
                    tone: StatusTone.info,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FadeSlideIn(
            delay: AppMotion.staggerFor(3),
            child: Column(
              children: [
                SettingRow(
                  icon: Icons.business_outlined,
                  label: 'Workspace',
                  value: orgName,
                ),
                SettingRow(
                  icon: Icons.stars_outlined,
                  label: 'Plan',
                  value: planName,
                ),
                SettingRow(
                  icon: Icons.language_outlined,
                  label: 'Website',
                  value: website,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FadeSlideIn(
            delay: AppMotion.staggerFor(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI & integrations',
                  style: AppTextStyles.subSectionHeading,
                ),
                const SizedBox(height: 10),
                AppSurfaceCard(
                  onTap: _savingKey ? null : _addOpenAiKey,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  borderRadius: 16,
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: AppColors.green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'OpenAI',
                                  style: AppTextStyles.tileTitle.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                if (!loadingKeys)
                                  StatusBadge(
                                    label: hasOpenAi ? 'Active' : 'Not set',
                                    tone: hasOpenAi
                                        ? StatusTone.success
                                        : StatusTone.neutral,
                                    showDot: hasOpenAi,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              loadingKeys
                                  ? 'Checking connection…'
                                  : hasOpenAi
                                  ? 'Connected · key is encrypted'
                                  : 'Connect a key for AI research and workflows',
                              style: AppTextStyles.small,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _savingKey ? null : _addOpenAiKey,
                        child: Text(
                          _savingKey
                              ? 'Saving…'
                              : hasOpenAi
                              ? 'Update'
                              : 'Connect',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FadeSlideIn(
            delay: AppMotion.staggerFor(5),
            child: OutlinedButton.icon(
              onPressed: () => ref.read(sessionProvider.notifier).signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ),
        ],
      ),
    );
  }
}
