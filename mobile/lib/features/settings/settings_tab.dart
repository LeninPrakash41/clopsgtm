import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/external_links.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/account.dart';
import '../../data/models/api_key_info.dart';
import '../../data/models/company.dart';
import '../../state/session_provider.dart';
import '../../state/settings_provider.dart';
import '../../state/workspace_provider.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/pressable_scale.dart';
import '../shared/widgets/section_header.dart';
import '../shared/widgets/status_badge.dart';
import '../shared/widgets/user_avatar.dart';
import '../shell/widgets/tab_intro_strip.dart';
import 'change_password_screen.dart';
import 'company_workspaces_screen.dart';
import 'delete_account_screen.dart';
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

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(workspaceProvider.notifier).refresh(),
      ref.refresh(apiKeysProvider.future),
    ]);
  }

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

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?', style: AppTextStyles.sectionHeading),
        content: const Text(
          'You will need to sign in again to access your workspace.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorText,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final Account? account = ref.watch(sessionProvider).value;
    final workspace = ref.watch(workspaceProvider).value;
    final companies = workspace?.companies ?? const <Company>[];
    final Company? company = workspace?.selectedCompany;
    final companyCount = companies.length;
    final keysAsync = ref.watch(apiKeysProvider);
    final appVersion = ref.watch(appVersionProvider).value ?? '';

    final fullName = Formatters.displayName(account?.user.fullName);
    final email = account?.user.email ?? '';
    final orgName =
        account?.organization?.name ?? company?.name ?? 'Your organization';
    final visibleCompanies = companies.take(4).toList();
    final orgShownAsCompany = visibleCompanies.any(
      (item) => item.name.trim().toLowerCase() == orgName.trim().toLowerCase(),
    );
    final planName = Formatters.titleCase(
      account?.subscription?.planCode ?? 'free',
    );
    final rawWebsite = company?.websiteUrl ?? '';
    final website = rawWebsite.isNotEmpty
        ? Formatters.extractHost(rawWebsite)
        : 'Not set';

    ApiKeyInfo? openAiKey;
    for (final item in keysAsync.value ?? const <ApiKeyInfo>[]) {
      if (item.provider == 'openai') {
        openAiKey = item;
        break;
      }
    }
    final hasOpenAi = openAiKey != null;
    final loadingKeys = keysAsync.isLoading;

    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.green,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            14,
            AppSpacing.xl,
            108 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const FadeSlideIn(
              child: TabIntroStrip(
                icon: Icons.tune_rounded,
                label: 'Account & workspace',
                iconTint: AppColors.blueTint,
                iconColor: AppColors.workflowIcon,
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: AppMotion.staggerFor(2),
              child: AppSurfaceCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                borderRadius: AppRadius.panel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontSize: 15,
                                ),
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
                          label: Formatters.titleCase(
                            account?.role ?? 'member',
                          ),
                          tone: StatusTone.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (!orgShownAsCompany)
                          _MetaPill(
                            icon: Icons.business_outlined,
                            label: orgName,
                          ),
                        // _MetaPill(
                        //   icon: Icons.stars_outlined,
                        //   label: '$planName plan',
                        // ),
                        ...visibleCompanies.map(
                          (item) => _MetaPill(
                            icon: Icons.apartment_rounded,
                            label: item.name,
                            highlighted: item.id == company?.id,
                            onTap: item.id == company?.id
                                ? null
                                : () {
                                    ref
                                        .read(workspaceProvider.notifier)
                                        .selectCompany(item.id);
                                    showAppSnackBar(
                                      context,
                                      'Switched to ${item.name}.',
                                    );
                                  },
                          ),
                        ),
                        if (companies.length > 4)
                          _MetaPill(
                            icon: Icons.more_horiz_rounded,
                            label: '+${companies.length - 4} more',
                            onTap: () => Navigator.push(
                              context,
                              AppPageRoute(
                                builder: (_) =>
                                    const CompanyWorkspacesScreen(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Workspace'),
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
                      icon: Icons.apartment_rounded,
                      label: 'Company workspaces',
                      subtitle: 'Add, switch, or edit',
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
                      indent: 62,
                      endIndent: 20,
                    ),
                    SettingRow(
                      grouped: true,
                      icon: Icons.language_outlined,
                      label: 'Website',
                      subtitle: website,
                      value: '',
                      trailingIcon: Icons.open_in_new_rounded,
                      onTap: rawWebsite.isEmpty
                          ? null
                          : () => openExternalWebsite(context, rawWebsite),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                      indent: 62,
                       endIndent:20,
                    ),
                    SettingRow(
                      grouped: true,
                      icon: Icons.stars_outlined,
                      iconTint: AppColors.workflowTint,
                      iconColor: AppColors.workflowIcon,
                      label: 'Plan',
                      value: '$planName plan',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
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
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'OpenAI',
                                style: AppTextStyles.tileTitle.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                              if (!loadingKeys)
                                StatusBadge(
                                  label: hasOpenAi ? 'Active' : 'Not set',
                                  tone: hasOpenAi
                                      ? StatusTone.success
                                      : StatusTone.neutral,
                                  showDot: hasOpenAi,
                                ),
                              if (hasOpenAi && openAiKey.hint.isNotEmpty)
                                StatusBadge(
                                  label: '•••• ${openAiKey.hint}',
                                  tone: StatusTone.neutral,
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
            const SizedBox(height: AppSpacing.xl),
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
                      iconTint: AppColors.blueTint,
                      iconColor: AppColors.workflowIcon,
                      label: 'Change password',
                      subtitle: 'Update your sign-in credentials',
                      value: '',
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
                      indent: 62,
                       endIndent:20,
                    ),
                    SettingRow(
                      grouped: true,
                      icon: Icons.help_outline_rounded,
                      label: 'Help center',
                      subtitle: 'Guides & troubleshooting',
                      value: '10 guides',
                      onTap: () => Navigator.push(
                        context,
                        AppPageRoute(builder: (_) => const HelpCenterScreen()),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                      indent: 62,
                      endIndent: 20,
                    ),
                    SettingRow(
                      grouped: true,
                      icon: Icons.person_remove_outlined,
                      iconTint: AppColors.errorSurface,
                      iconColor: AppColors.errorText,
                      label: 'Delete account',
                      subtitle: 'Permanently remove account and data',
                      value: '',
                      onTap: () => Navigator.push(
                        context,
                        AppPageRoute(
                          builder: (_) => const DeleteAccountScreen(),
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
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.errorText,
                      side: const BorderSide(color: AppColors.errorBorder),
                    ),
                    onPressed: _confirmSignOut,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign out'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                appVersion.isEmpty
                    ? 'Clops GTM Mobile'
                    : 'Clops GTM Mobile · $appVersion',
                style: AppTextStyles.small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    this.highlighted = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.mintTint : AppColors.neutralSurface,
        borderRadius: radius,
        border: Border.all(
          color: highlighted
              ? AppColors.green.withValues(alpha: 0.28)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.green),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small.copyWith(
                color: highlighted ? AppColors.green : AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: pill),
    );
  }
}
