import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/research_run.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/fade_slide_in.dart';
import 'research_report_screen.dart';
import 'widgets/research_tile.dart';

class ResearchTab extends StatelessWidget {
  const ResearchTab({
    super.key,
    required this.research,
    required this.onStartResearch,
    this.isRunning = false,
  });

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
  Widget build(BuildContext context) => SliverList(
    delegate: SliverChildListDelegate([
      const FadeSlideIn(
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 18),
          child: Text(
            'Useful evidence about your market, customers, and competitors. Pull down to refresh.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      ),
      FadeSlideIn(
        delay: AppMotion.staggerFor(1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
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
                        Icons.auto_awesome,
                        key: ValueKey('icon'),
                      ),
              ),
              label: Text(
                isRunning ? 'Analyzing website…' : 'Analyze my website',
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (research.isEmpty)
        const FadeSlideIn(
          delay: Duration(milliseconds: 110),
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
      else
        ...research.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              11,
            ),
            child: FadeSlideIn(
              delay: AppMotion.staggerFor(entry.key + 2),
              child: ResearchTile(
                item: entry.value,
                onTap: () => _openReport(context, entry.value),
              ),
            ),
          ),
        ),
    ]),
  );
}
