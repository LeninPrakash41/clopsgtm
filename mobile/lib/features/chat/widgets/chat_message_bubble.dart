import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/chat_message.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/markdown_report_body.dart';
import '../../shared/widgets/status_badge.dart';
import '../models/chat_response_sections.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final time = Formatters.displayTime(message.createdAt);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxBubbleWidth = message.isUser
            ? constraints.maxWidth * 0.80
            : constraints.maxWidth * 0.95;

        return Align(
          alignment: message.isUser
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            child: Column(
              crossAxisAlignment: message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (message.isUser)
                  _UserPromptBubble(content: message.content)
                else
                  _AssistantResponseCard(message: message),
                if (time.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      time,
                      style: AppTextStyles.small.copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UserPromptBubble extends StatelessWidget {
  const _UserPromptBubble({required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.heroStart, AppColors.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(6),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        content,
        style: AppTextStyles.body.copyWith(
          color: Colors.white,
          height: 1.48,
        ),
      ),
    );
  }
}

class _AssistantResponseCard extends StatelessWidget {
  const _AssistantResponseCard({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final parsed = ChatResponseParser.parse(message.content);
    final actionDetails = message.actionDetails;
    final bodyStyle = AppTextStyles.body.copyWith(height: 1.5);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 14,
                color: AppColors.green,
              ),
              const SizedBox(width: 5),
              Text(
                'GTM Copilot',
                style: AppTextStyles.badge.copyWith(color: AppColors.green),
              ),
              if (message.isFallbackResponse) ...[
                const SizedBox(width: 8),
                const StatusBadge(
                  label: 'Workspace guidance',
                  tone: StatusTone.warning,
                ),
              ],
              const Spacer(),
              IconButton(
                tooltip: 'Copy response',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 28,
                  minHeight: 28,
                ),
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text: MarkdownReportBody.toPlainText(message.content),
                    ),
                  );
                  showAppSnackBar(context, 'Copied response');
                },
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: parsed.hasStructuredSections
                ? _StructuredResponseBody(parsed: parsed, bodyStyle: bodyStyle)
                : MarkdownReportBody(
                    markdown: message.content,
                    baseStyle: bodyStyle,
                  ),
          ),
          if (actionDetails.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
            _ActionSummaryList(details: actionDetails),
          ],
        ],
      ),
    );
  }
}

class _StructuredResponseBody extends StatelessWidget {
  const _StructuredResponseBody({
    required this.parsed,
    required this.bodyStyle,
  });

  final StructuredChatResponse parsed;
  final TextStyle bodyStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parsed.leadMarkdown != null) ...[
          MarkdownReportBody(
            markdown: parsed.leadMarkdown!,
            baseStyle: bodyStyle,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        ...parsed.sections.asMap().entries.map((entry) {
          final isLast = entry.key == parsed.sections.length - 1;
          final section = entry.value;
          return Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: section.iconBackground,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(
                        section.icon,
                        size: 14,
                        color: section.iconColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        section.title,
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                MarkdownReportBody(
                  markdown: section.markdownBody,
                  baseStyle: bodyStyle,
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _ActionSummaryList extends StatelessWidget {
  const _ActionSummaryList({required this.details});

  final List<ChatActionDetail> details;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: details.asMap().entries.map((entry) {
        final isLast = entry.key == details.length - 1;
        final item = entry.value;
        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              StatusBadge(
                label: item.badgeLabel,
                tone: item.isWarning ? StatusTone.warning : StatusTone.success,
                showDot: true,
              ),
              if (item.detailText != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.detailText!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.small.copyWith(
                      color: item.isWarning
                          ? AppColors.warningText
                          : AppColors.bodyText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}

class ChatWorkingBubble extends StatelessWidget {
  const ChatWorkingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.green,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Working with your GTM workspace…',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
