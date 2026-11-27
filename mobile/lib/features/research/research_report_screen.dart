import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/research_run.dart';
import '../shared/widgets/report_viewer.dart';

class ResearchReportScreen extends StatelessWidget {
  const ResearchReportScreen({super.key, required this.item});

  final ResearchRun item;

  @override
  Widget build(BuildContext context) {
    final entries = item.sectionEntries;

    return Scaffold(
      appBar: AppBar(title: const Text('Market report')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          30,
        ),
        children: [
          ReportHeader(
            title: item.displayTitle,
            status: item.status,
            createdAt: item.createdAt,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (item.findings != null)
            ...entries.asMap().entries.map(
              (indexed) => ReportSectionCard(
                index: indexed.key,
                title: Formatters.humanizeKey(indexed.value.key),
                value: indexed.value.value,
              ),
            )
          else
            const ReportSectionCard(
              title: 'Findings',
              value: 'No findings are available yet.',
            ),
          if (item.sources != null)
            ReportSectionCard(
              index: entries.length,
              title: 'Sources',
              value: item.sources,
            ),
        ],
      ),
    );
  }
}
