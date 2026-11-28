import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../state/workspace_provider.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/status_badge.dart';
import 'data/help_topics.dart';

class HelpCenterScreen extends ConsumerStatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openTarget(HelpActionTarget target) {
    final tabIndex = switch (target) {
      HelpActionTarget.overview => 0,
      HelpActionTarget.research => 1,
      HelpActionTarget.workflows => 2,
      HelpActionTarget.settings => 3,
    };
    ref.read(navigationTabProvider.notifier).select(tabIndex);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final topics = clopsHelpTopics.where((t) => t.matches(_query)).toList();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          title: const Text('Help center'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xxxl,
            ),
            children: [
              FadeSlideIn(
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  borderRadius: AppRadius.panel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.mintTint,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: const Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.green,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CLOPS GTM HELP CENTER',
                                  style: AppTextStyles.badge.copyWith(
                                    color: AppColors.green,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Learn the workspace',
                                  style: AppTextStyles.tileTitle,
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: '${topics.length} guides',
                            tone: StatusTone.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'Step-by-step guides for research, workflows, prospecting, approvals, integrations, and troubleshooting.',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search help and docs',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.muted,
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.muted,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (topics.isEmpty)
                const FadeSlideIn(
                  child: EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No help articles match',
                    subtitle:
                        'Try "agent", "webhook", "email", or "workflow".',
                  ),
                )
              else
                ...topics.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: FadeSlideIn(
                      delay: AppMotion.staggerFor(entry.key),
                      child: _HelpTopicCard(
                        topic: entry.value,
                        initiallyExpanded: entry.key == 0 || _query.isNotEmpty,
                        onOpenRelated: () => _openTarget(entry.value.target),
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

class _HelpTopicCard extends StatefulWidget {
  const _HelpTopicCard({
    required this.topic,
    required this.initiallyExpanded,
    required this.onOpenRelated,
  });

  final HelpTopic topic;
  final bool initiallyExpanded;
  final VoidCallback onOpenRelated;

  @override
  State<_HelpTopicCard> createState() => _HelpTopicCardState();
}

class _HelpTopicCardState extends State<_HelpTopicCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant _HelpTopicCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded != oldWidget.initiallyExpanded &&
        widget.initiallyExpanded) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.largeCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.largeCard),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.mintTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.help_outline_rounded,
                      color: AppColors.green,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusBadge(
                          label: widget.topic.category,
                          tone: StatusTone.neutral,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.topic.title,
                          style: AppTextStyles.tileTitle.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.topic.description,
                          style: AppTextStyles.small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: reduce ? Duration.zero : AppMotion.fast,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: reduce ? Duration.zero : AppMotion.normal,
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ...widget.topic.steps.asMap().entries.map(
                          (step) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.mintTint,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${step.key + 1}',
                                    style: AppTextStyles.badge.copyWith(
                                      color: AppColors.green,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    step.value,
                                    style: AppTextStyles.body.copyWith(
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextButton.icon(
                          onPressed: widget.onOpenRelated,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.green,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                          ),
                          label: Text(widget.topic.actionLabel),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
