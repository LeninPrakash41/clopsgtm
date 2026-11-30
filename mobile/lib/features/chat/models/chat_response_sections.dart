import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

class ChatResponseSection {
  const ChatResponseSection({
    required this.title,
    required this.markdownBody,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final String title;
  final String markdownBody;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
}

class StructuredChatResponse {
  const StructuredChatResponse({
    this.leadMarkdown,
    required this.sections,
  });

  final String? leadMarkdown;
  final List<ChatResponseSection> sections;

  bool get hasStructuredSections =>
      sections.length >= 2 || (leadMarkdown != null && sections.isNotEmpty);
}

/// Parses assistant responses into an optional lead summary + structured sections
/// so multi-part answers, prompts, and task reports render cleanly on mobile.
abstract final class ChatResponseParser {
  static final RegExp _headingHashes = RegExp(r'^#{1,4}\s+(.+?)\s*#*$');
  static final RegExp _headingBold = RegExp(r'^\*\*([^*\n]{3,72}?)\*\*:?\s*$');
  static final RegExp _legacyFallback = RegExp(
    r'^I[’\x27]m connected to the (.+?) workspace \(([^)]+)\)\.\s*'
    r'Enabled agents:\s*(.+?)\.\s*'
    r'Saved context:\s*(.+?)\s*'
    r'Workflows:\s*(.+?)\.\s*'
    r'(Add an OpenAI API key.*)$',
    dotAll: true,
  );

  static StructuredChatResponse parse(String rawContent) {
    final normalized = _normalizeLegacyFallback(rawContent.trim());
    if (normalized.isEmpty) {
      return const StructuredChatResponse(sections: []);
    }

    final lines = normalized.split(RegExp(r'\r?\n'));
    final leadLines = <String>[];
    final parsedSections = <({String title, List<String> lines})>[];
    String? currentTitle;
    var currentLines = <String>[];
    var inCodeFence = false;

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        inCodeFence = !inCodeFence;
      }

      if (!inCodeFence) {
        final hashMatch = _headingHashes.firstMatch(trimmed);
        final boldMatch =
            hashMatch == null ? _headingBold.firstMatch(trimmed) : null;
        final headingMatch = hashMatch ?? boldMatch;

        if (headingMatch != null) {
          final cleanedTitle = headingMatch
              .group(1)!
              .replaceAll('**', '')
              .replaceFirst(RegExp(r':$'), '')
              .trim();

          if (cleanedTitle.isNotEmpty) {
            if (currentTitle != null &&
                currentLines.any((line) => line.trim().isNotEmpty)) {
              parsedSections.add((title: currentTitle, lines: currentLines));
            }
            currentTitle = cleanedTitle;
            currentLines = <String>[];
            continue;
          }
        }
      }

      if (currentTitle == null) {
        leadLines.add(rawLine);
      } else {
        currentLines.add(rawLine);
      }
    }

    if (currentTitle != null &&
        currentLines.any((line) => line.trim().isNotEmpty)) {
      parsedSections.add((title: currentTitle, lines: currentLines));
    }

    final lead = leadLines.join('\n').trim();
    final sections = parsedSections
        .map((entry) => _buildSection(entry.title, entry.lines.join('\n').trim()))
        .where((section) => section.markdownBody.isNotEmpty)
        .toList(growable: false);

    return StructuredChatResponse(
      leadMarkdown: lead.isEmpty ? null : lead,
      sections: sections,
    );
  }

  /// Reformats historical one-line fallback_chat database messages into readable
  /// Markdown sections so saved threads look clean without re-sending prompts.
  static String _normalizeLegacyFallback(String text) {
    final match = _legacyFallback.firstMatch(text);
    if (match == null) return text;

    final company = match.group(1)!.trim();
    final website = match.group(2)!.trim();
    final agents = match.group(3)!.trim();
    final context = match.group(4)!.trim();
    final workflows = match.group(5)!.trim();
    final tip = match.group(6)!.trim();

    return [
      'Connected to **$company** ($website).',
      '',
      '### Workspace snapshot',
      '- **Enabled agents:** $agents',
      '- **Saved context:** $context',
      '- **Workflows:** $workflows',
      '',
      '### Next step',
      '> $tip',
    ].join('\n');
  }

  static ChatResponseSection _buildSection(String title, String body) {
    final lower = title.toLowerCase();
    if (_matchesAny(lower, ['audience', 'icp', 'buyer', 'customer', 'persona'])) {
      return ChatResponseSection(
        title: title,
        markdownBody: body,
        icon: Icons.groups_rounded,
        iconColor: const Color(0xFF557EA7),
        iconBackground: AppColors.blueTint,
      );
    }
    if (_matchesAny(lower, ['risk', 'gap', 'warning', 'assumption', 'blocker', 'attention'])) {
      return ChatResponseSection(
        title: title,
        markdownBody: body,
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.warningText,
        iconBackground: AppColors.warningSurface,
      );
    }
    if (_matchesAny(lower, ['next', 'action', 'step', 'plan', 'launch', 'recommend', 'channel', 'strategy'])) {
      return ChatResponseSection(
        title: title,
        markdownBody: body,
        icon: Icons.bolt_rounded,
        iconColor: AppColors.green,
        iconBackground: AppColors.mintTint,
      );
    }
    if (_matchesAny(lower, ['research', 'market', 'competitor', 'signal', 'snapshot', 'context', 'summary', 'overview'])) {
      return ChatResponseSection(
        title: title,
        markdownBody: body,
        icon: Icons.insights_rounded,
        iconColor: const Color(0xFF7861AD),
        iconBackground: const Color(0xFFF2EFFB),
      );
    }
    if (_matchesAny(lower, ['workflow', 'agent', 'draft', 'created', 'task'])) {
      return ChatResponseSection(
        title: title,
        markdownBody: body,
        icon: Icons.account_tree_rounded,
        iconColor: const Color(0xFFBD7955),
        iconBackground: const Color(0xFFFFF3EB),
      );
    }
    return ChatResponseSection(
      title: title,
      markdownBody: body,
      icon: Icons.notes_rounded,
      iconColor: AppColors.green,
      iconBackground: AppColors.mintTint,
    );
  }

  static bool _matchesAny(String text, List<String> keywords) =>
      keywords.any(text.contains);
}
