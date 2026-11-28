import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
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
import '../shared/widgets/pressable_scale.dart';
import '../shared/widgets/section_header.dart';
import '../shared/widgets/status_badge.dart';
import '../shared/widgets/user_avatar.dart';
import 'change_password_screen.dart';
import 'company_workspaces_screen.dart';
import 'help_center_screen.dart';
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
    final workspace = ref.watch(workspaceProvider).value;
    final Company? company = workspace?.selectedCompany;
    final companyCount = workspace?.companies.length ?? 0;
    final keysAsync = ref.watch(apiKeysProvider);

    final fullName = account?.user.fullName ?? 'Founder';
    final email = account?.user.email ?? '';
    final orgName =
        account?.organization?.name ?? company?.name ?? 'Your organization';
    final planName = Formatters.titleCase(
      account?.subscription?.planCode ?? 'free',
    );
    final rawWebsite = company?.websiteUrl ?? '';
    final website = rawWebsite.isNotEmpty
        ? Formatters.extractHost(rawWebsite)
        : 'Not set';

    final hasOpenAi =
        keysAsync.value?.any((k) => k.provider == 'openai') ?? false;
    final loadingKeys = keysAsync.isLoading;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          18,
          AppSpacing.xl,
          108 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          FadeSlideIn(
            child: Row(
              children: [
                const BrandMark(compact: true),
                const Spacer(),
                UserAvatar(name: fullName, radius: 19),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FadeSlideIn(
            delay: AppMotion.staggerFor(1),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account & workspace', style: AppTextStyles.bodyMuted),
                SizedBox(height: 4),
                Text('Settings', style: AppTextStyles.pageTitle),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            delay: AppMotion.staggerFor(2),
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              borderRadius: AppRadius.panel,
              child: Row(
                children: [
                  UserAvatar(name: fullName, radius: 24),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(
                    label: Formatters.titleCase(account?.role ?? 'member'),
                    tone: StatusTone.info,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Workspace',
            actionLabel: 'Manage',
            onAction: () => Navigator.push(
              context,
              AppPageRoute(builder: (_) => const CompanyWorkspacesScreen()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FadeSlideIn(
            delay: AppMotion.staggerFor(3),
            child: AppSurfaceCard(
              padding: EdgeInsets.zero,
              borderRadius: AppRadius.largeCard,
              child: Column(
                children: [
                  SettingRow(
                    grouped: true,
                    icon: Icons.business_outlined,
                    label: 'Workspace',
                    value: orgName,
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                    indent: 60,
                  ),
                  SettingRow(
                    grouped: true,
                    icon: Icons.apartment_rounded,
                    label: 'Company workspaces',
                    value:
                        '$companyCount ${companyCount == 1 ? 'company' : 'companies'}',
                    onTap: () => Navigator.push(
                      context,
                      AppPageRoute(
                        builder: (_) => const CompanyWorkspacesScreen(),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                    indent: 60,
                  ),
                  SettingRow(
                    grouped: true,
                    icon: Icons.stars_outlined,
                    label: 'Plan',
                    value: planName,
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                    indent: 60,
                  ),
                  SettingRow(
                    grouped: true,
                    icon: Icons.language_outlined,
                    label: 'Website',
                    value: website,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'AI & integrations'),
          const SizedBox(height: AppSpacing.sm),
          FadeSlideIn(
            delay: AppMotion.staggerFor(4),
            child: AppSurfaceCard(
              onTap: _savingKey ? null : _addOpenAiKey,
              padding: const EdgeInsets.all(AppSpacing.lg),
              borderRadius: AppRadius.largeCard,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.mintTint,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: AppColors.green.withValues(alpha: 0.12),
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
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
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: _savingKey ? null : _addOpenAiKey,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.green,
                      backgroundColor: AppColors.mintTint,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Security & support'),
          const SizedBox(height: AppSpacing.sm),
          FadeSlideIn(
            delay: AppMotion.staggerFor(5),
            child: AppSurfaceCard(
              padding: EdgeInsets.zero,
              borderRadius: AppRadius.largeCard,
              child: Column(
                children: [
                  SettingRow(
                    grouped: true,
                    icon: Icons.lock_outline_rounded,
                    label: 'Change password',
                    value: 'Update',
                    onTap: () => Navigator.push(
                      context,
                      AppPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                    indent: 60,
                  ),
                  SettingRow(
                    grouped: true,
                    icon: Icons.help_outline_rounded,
                    label: 'Help center',
                    value: 'Guides & docs',
                    onTap: () => Navigator.push(
                      context,
                      AppPageRoute(
                        builder: (_) => const HelpCenterScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeSlideIn(
            delay: AppMotion.staggerFor(6),
            child: PressableScale(
              scaleOnly: true,
              haptic: true,
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => ref.read(sessionProvider.notifier).signOut(),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign out'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
