import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/workflow.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/report_viewer.dart';

class WorkflowReportScreen extends StatelessWidget {
  const WorkflowReportScreen({
    super.key,
    required this.workflow,
    required this.run,
  });

  final Workflow workflow;
  final WorkflowRun run;

  @override
  Widget build(BuildContext context) {
    final steps = run.steps;
    final note = run.note;

    return Scaffold(
      appBar: AppBar(title: const Text('Workflow report')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.sm,
          AppSpacing.xl,
          AppSpacing.xxxl,
        ),
        children: [
          ReportHeader(
            title: workflow.name,
            status: run.status,
            createdAt: run.createdAt,
          ),
          if (note != null && note.isNotEmpty)
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: Container(
                margin: const EdgeInsets.only(top: AppSpacing.lg, bottom: 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.noteSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.noteText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        note,
                        style: const TextStyle(
                          color: AppColors.noteText,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          if (steps.isEmpty)
            ReportSectionCard(
              title: 'Output',
              value: run.outputData ?? 'No workflow output was returned.',
            )
          else
            ...steps.asMap().entries.map((entry) {
              final stepNumber = (entry.key + 1).toString().padLeft(2, '0');
              return ReportSectionCard(
                index: entry.key,
                title: '$stepNumber  ${entry.value.title}',
                value: entry.value.value,
              );
            }),
        ],
      ),
    );
  }
}
