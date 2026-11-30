import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/external_links.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/research_run.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/markdown_report_body.dart';
import '../shared/widgets/report_viewer.dart';
import '../shared/widgets/status_badge.dart';
import 'models/report_sections.dart';

class ResearchReportScreen extends StatelessWidget {
  const ResearchReportScreen({super.key, required this.item});

  final ResearchRun item;

  @override
  Widget build(BuildContext context) {
    final analysis = item.primaryAnalysisText;
    final pmfReport = item.pmfStructuredReport;
    final sources = item.parsedSources;
    final sections = analysis != null
        ? ReportSectionParser.parse(analysis)
        : const <CategorizedReportSection>[];
    final extraEntries = item.sectionEntries
        .where(
          (e) => const {
            'market',
            'audience',
            'recommendations',
          }.contains(e.key) &&
              e.value != null &&
              e.value.toString().trim().isNotEmpty,
        )
        .toList(growable: false);
    final sourceHost = Formatters.extractHost(item.sourceUrl);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Market report'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ReportHeader(
            title: item.displayTitle,
            status: item.status,
            createdAt: item.createdAt,
          ),
          if (sourceHost.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                onTap: () => openExternalWebsite(context, item.sourceUrl),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.public_rounded,
                        size: 14,
                        color: AppColors.green,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          sourceHost,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 13,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (item.isPmfReport && pmfReport != null)
            _PmfStructuredReportView(report: pmfReport)
          else if (analysis != null) ...[
            _ResearchBriefHeader(
              categoryCount: sections.length,
              onCopyAll: () async {
                await Clipboard.setData(
                  ClipboardData(text: MarkdownReportBody.toPlainText(analysis)),
                );
                if (context.mounted) {
                  showAppSnackBar(context, 'Full report copied.');
                }
              },
            ),
            ...sections.asMap().entries.map(
              (indexed) => _WebStyledSectionCard(
                index: indexed.key,
                section: indexed.value,
              ),
            ),
            ...extraEntries.asMap().entries.map(
              (indexed) => ReportSectionCard(
                index: sections.length + indexed.key,
                title: Formatters.humanizeKey(indexed.value.key),
                value: indexed.value.value,
              ),
            ),
            if (sources.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _ResearchSourcesShelf(sources: sources),
            ],
          ] else
            const ReportSectionCard(
              title: 'Findings',
              value: 'No findings are available yet.',
            ),
        ],
      ),
    );
  }
}

class _ResearchBriefHeader extends StatelessWidget {
  const _ResearchBriefHeader({
    required this.categoryCount,
    required this.onCopyAll,
  });

  final int categoryCount;
  final VoidCallback onCopyAll;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.green),
          const SizedBox(width: 6),
          Text(
            'RESEARCH BRIEF',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.green,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$categoryCount ${categoryCount == 1 ? 'category' : 'categories'} · sourced analysis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
          ),
          TextButton.icon(
            onPressed: onCopyAll,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.copy_rounded, size: 14),
            label: Text(
              'Copy',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WebStyledSectionCard extends StatelessWidget {
  const _WebStyledSectionCard({required this.index, required this.section});

  final int index;
  final CategorizedReportSection section;

  @override
  Widget build(BuildContext context) {
    final category = section.category;

    return FadeSlideIn(
      delay: AppMotion.staggerFor(index + 1),
      child: AppSurfaceCard(
        margin: const EdgeInsets.only(top: AppSpacing.md),
        padding: const EdgeInsets.all(16),
        borderRadius: AppRadius.largeCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: category.iconBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    category.icon,
                    size: 17,
                    color: category.iconColor,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    category.title,
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy section',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    final plain = MarkdownReportBody.toPlainText(
                      section.markdownBody,
                    );
                    await Clipboard.setData(
                      ClipboardData(text: '${category.title}\n\n$plain'),
                    );
                    if (context.mounted) {
                      showAppSnackBar(context, '${category.title} copied.');
                    }
                  },
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            const SizedBox(height: 12),
            MarkdownReportBody(markdown: section.markdownBody),
          ],
        ),
      ),
    );
  }
}

class _ResearchSourcesShelf extends StatelessWidget {
  const _ResearchSourcesShelf({required this.sources});

  final List<ReportSourceLink> sources;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        borderRadius: AppRadius.largeCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.public_rounded,
                  size: 16,
                  color: AppColors.green,
                ),
                const SizedBox(width: 7),
                Text(
                  'Research sources',
                  style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                ),
                const Spacer(),
                Text(
                  '${sources.length} ${sources.length == 1 ? 'reference' : 'references'}',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...sources.asMap().entries.map((entry) {
              final idx = entry.key;
              final src = entry.value;
              final isLast = idx == sources.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => openExternalWebsite(context, src.url),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Text(
                          (idx + 1).toString().padLeft(2, '0'),
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            src.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 14,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _PmfStructuredReportView extends StatelessWidget {
  const _PmfStructuredReportView({required this.report});

  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final score = ((report['overall_score'] as num?)?.toInt() ?? 0).clamp(
      0,
      100,
    );
    final recommendation = Formatters.titleCase(
      report['recommendation']?.toString() ?? 'review',
    );
    final confidence = report['confidence']?.toString() ?? 'low';
    final title = report['title']?.toString() ?? 'Product Market Fit assessment';
    final summary = report['executive_summary']?.toString() ?? '';
    final dimensions = report['dimensions'] is List
        ? report['dimensions'] as List
        : const [];
    final icp = report['ideal_customer_profile'] is Map
        ? Map<String, dynamic>.from(report['ideal_customer_profile'] as Map)
        : const <String, dynamic>{};
    final alternatives = report['alternatives'] is List
        ? report['alternatives'] as List
        : const [];
    final experiments = report['validation_experiments'] is List
        ? report['validation_experiments'] as List
        : const [];
    final risks = report['risks'] is List ? report['risks'] as List : const [];
    final assumptions = report['assumptions_to_test'] is List
        ? report['assumptions_to_test'] as List
        : const [];
    final rawSources = report['sources'] is List
        ? report['sources'] as List
        : const [];
    final sources = rawSources
        .whereType<Map>()
        .map(
          (m) => ReportSourceLink(
            title: (m['title'] ?? m['url'] ?? '').toString(),
            url: (m['url'] ?? '').toString(),
          ),
        )
        .where((s) => s.url.isNotEmpty)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(18),
          borderRadius: AppRadius.largeCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppColors.mintTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.green.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$score',
                      style: AppTextStyles.metricValue.copyWith(
                        color: AppColors.green,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DIRECTIONAL FIT ASSESSMENT',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.green,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(title, style: AppTextStyles.cardTitle),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusBadge(
                    label: recommendation,
                    tone: StatusTone.success,
                  ),
                  StatusBadge(
                    label: '$confidence confidence',
                    tone: StatusTone.neutral,
                  ),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                MarkdownReportBody(markdown: summary),
              ],
            ],
          ),
        ),
        if (dimensions.isNotEmpty)
          ReportSectionCard(
            index: 1,
            title: 'Fit dimensions',
            value: dimensions
                .whereType<Map>()
                .map(
                  (d) =>
                      '**${d['name']} (${d['score']}/100):** ${d['rationale'] ?? ''}',
                )
                .toList(),
          ),
        if (icp.isNotEmpty)
          ReportSectionCard(
            index: 2,
            title: 'Best initial customer',
            value: icp,
          ),
        if (report['problem_statement'] != null || alternatives.isNotEmpty)
          ReportSectionCard(
            index: 3,
            title: 'Problem & alternatives',
            value: {
              if (report['problem_statement'] != null)
                'problem': report['problem_statement'],
              if (report['differentiation'] != null)
                'differentiation': report['differentiation'],
              if (alternatives.isNotEmpty) 'alternatives': alternatives,
            },
          ),
        if (experiments.isNotEmpty)
          ReportSectionCard(
            index: 4,
            title: 'Validation experiments',
            value: experiments,
          ),
        if (risks.isNotEmpty || assumptions.isNotEmpty)
          ReportSectionCard(
            index: 5,
            title: 'Risks & assumptions',
            value: {
              if (risks.isNotEmpty) 'risks': risks,
              if (assumptions.isNotEmpty) 'assumptions_to_test': assumptions,
            },
          ),
        if (sources.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _ResearchSourcesShelf(sources: sources),
        ],
      ],
    );
  }
}
