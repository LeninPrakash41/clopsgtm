import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/company.dart';
import '../../data/models/research_run.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/pressable_scale.dart';
import '../shared/widgets/section_header.dart';
import '../shared/widgets/status_badge.dart';
import 'research_report_screen.dart';
import 'widgets/research_tile.dart';

class ResearchTab extends StatelessWidget {
  const ResearchTab({
    super.key,
    this.company,
    required this.research,
    required this.onStartResearch,
    this.isRunning = false,
  });

  final Company? company;
  final List<ResearchRun> research;
  final VoidCallback onStartResearch;
  final bool isRunning;

  void _openReport(BuildContext context, ResearchRun item) {
    Navigator.push(
      context,
      AppPageRoute(builder: (_) => ResearchReportScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final host = Formatters.extractHost(company?.websiteUrl ?? '');

    return SliverList(
      delegate: SliverChildListDelegate([
        FadeSlideIn(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(18),
              borderRadius: AppRadius.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(
                          Icons.insights_rounded,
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
                              company?.name ?? 'Website research',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.tileTitle.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            if (host.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(host, style: AppTextStyles.small),
                            ],
                          ],
                        ),
                      ),
                      StatusBadge(
                        label:
                            '${research.length} ${research.length == 1 ? 'report' : 'reports'}',
                        tone: StatusTone.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Useful evidence about your market, customers, and competitors. Pull down to refresh.',
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PressableScale(
                    scaleOnly: true,
                    haptic: true,
                    child: SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: isRunning ? null : onStartResearch,
                        icon: AnimatedSwitcher(
                          duration: AppMotion.fast,
                          child: isRunning
                              ? const SizedBox(
                                  key: ValueKey('spinner'),
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_awesome_rounded,
                                  key: ValueKey('icon'),
                                ),
                        ),
                        label: Text(
                          isRunning
                              ? 'Analyzing website…'
                              : 'Analyze my website',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        if (research.isEmpty)
          const FadeSlideIn(
            delay: Duration(milliseconds: 100),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: EmptyStateView(
                icon: Icons.insights_outlined,
                title: 'No reports yet',
                subtitle:
                    'Analyze your website to create a focused market report.',
              ),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: SectionHeader(
              title: 'Market reports',
              count: research.length,
            ),
          ),
          ...research.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                11,
              ),
              child: FadeSlideIn(
                delay: AppMotion.staggerFor(entry.key + 1),
                child: ResearchTile(
                  item: entry.value,
                  onTap: () => _openReport(context, entry.value),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
