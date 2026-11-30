import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/external_links.dart';

/// Renders clean formatted Markdown blocks (headings, paragraphs, bold/italic/code,
/// clickable links, bullet & numbered lists, blockquotes, horizontal rules,
/// fenced code blocks, and horizontally scrollable tables).
class MarkdownReportBody extends StatelessWidget {
  const MarkdownReportBody({
    super.key,
    required this.markdown,
    this.baseStyle,
  });

  final String markdown;
  final TextStyle? baseStyle;

  static String toPlainText(String md) {
    return md
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\(([^)]+)\)'),
          (m) => '${m[1]} (${m[2]})',
        )
        .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('`', '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(markdown);
    if (blocks.isEmpty) {
      return const Text('No details yet.', style: AppTextStyles.bodyMuted);
    }

    final textStyle = baseStyle ?? AppTextStyles.body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks.asMap().entries.map((entry) {
        final index = entry.key;
        final block = entry.value;
        final isLast = index == blocks.length - 1;
        final next = isLast ? null : blocks[index + 1];
        final double bottomGap;
        if (isLast) {
          bottomGap = 0;
        } else if (block is _MdBullet && next is _MdBullet) {
          bottomGap = 6;
        } else if (block is _MdHeading) {
          bottomGap = 6;
        } else if (next is _MdHeading) {
          bottomGap = 14;
        } else {
          bottomGap = 10;
        }
        return Padding(
          padding: EdgeInsets.only(bottom: bottomGap),
          child: _buildBlock(context, block, textStyle, isFirst: index == 0),
        );
      }).toList(),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    _MdBlock block,
    TextStyle textStyle, {
    required bool isFirst,
  }) {
    switch (block) {
      case _MdHeading(:final text, :final level):
        return Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : 2),
          child: Text(
            text,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: level <= 2 ? 15 : 13.5,
              color: AppColors.ink,
            ),
          ),
        );
      case _MdParagraph(:final text):
        return _RichInlineText(text: text, style: textStyle);
      case _MdBullet(:final text, :final number, :final indent):
        return Padding(
          padding: EdgeInsets.only(left: indent ? 16 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (number != null)
                Padding(
                  padding: const EdgeInsets.only(top: 1, right: 8),
                  child: Text(
                    '$number.',
                    style: AppTextStyles.labelBold.copyWith(
                      color: AppColors.green,
                      fontSize: 13,
                    ),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 9),
                  child: Icon(
                    Icons.circle,
                    size: 6,
                    color: AppColors.green,
                  ),
                ),
              Expanded(
                child: _RichInlineText(text: text, style: textStyle),
              ),
            ],
          ),
        );
      case _MdQuote(:final text):
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: const BoxDecoration(
            color: AppColors.noteSurface,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
            border: Border(
              left: BorderSide(color: AppColors.green, width: 3),
            ),
          ),
          child: _RichInlineText(
            text: text,
            style: textStyle.copyWith(color: AppColors.noteText),
          ),
        );
      case _MdDivider():
        return const Divider(height: 8, thickness: 1, color: AppColors.border);
      case _MdCodeBlock(:final code):
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.neutralSurface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.border),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              code,
              style: AppTextStyles.small.copyWith(
                fontFamily: 'monospace',
                color: AppColors.bodyText,
                fontSize: 12,
              ),
            ),
          ),
        );
      case _MdTable(:final headers, :final rows):
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: TableBorder.all(color: AppColors.border),
              children: [
                if (headers.isNotEmpty)
                  TableRow(
                    decoration: const BoxDecoration(
                      color: AppColors.neutralSurface,
                    ),
                    children: headers
                        .map(
                          (cell) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: _RichInlineText(
                              text: cell,
                              style: AppTextStyles.labelBold.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ...rows.map(
                  (row) => TableRow(
                    decoration: const BoxDecoration(color: AppColors.surface),
                    children: List.generate(
                      headers.isNotEmpty ? headers.length : row.length,
                      (idx) {
                        final cell = idx < row.length ? row[idx] : '';
                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: _RichInlineText(
                              text: cell,
                              style: AppTextStyles.small.copyWith(
                                color: AppColors.bodyText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}

sealed class _MdBlock {}

class _MdHeading extends _MdBlock {
  _MdHeading(this.text, this.level);
  final String text;
  final int level;
}

class _MdParagraph extends _MdBlock {
  _MdParagraph(this.text);
  final String text;
}

class _MdBullet extends _MdBlock {
  _MdBullet(this.text, {this.number, this.indent = false});
  final String text;
  final int? number;
  final bool indent;
}

class _MdQuote extends _MdBlock {
  _MdQuote(this.text);
  final String text;
}

class _MdDivider extends _MdBlock {}

class _MdCodeBlock extends _MdBlock {
  _MdCodeBlock(this.code);
  final String code;
}

class _MdTable extends _MdBlock {
  _MdTable(this.headers, this.rows);
  final List<String> headers;
  final List<List<String>> rows;
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return trimmed.split('|').map((c) => c.trim()).toList(growable: false);
}

bool _isTableSeparator(String line) =>
    RegExp(r'^\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?$').hasMatch(
      line.trim(),
    );

List<_MdBlock> _parseBlocks(String input) {
  final lines = input.split(RegExp(r'\r?\n'));
  final blocks = <_MdBlock>[];
  final paraBuffer = <String>[];

  void flushPara() {
    if (paraBuffer.isEmpty) return;
    final joined = paraBuffer.join(' ').trim();
    if (joined.isNotEmpty) blocks.add(_MdParagraph(joined));
    paraBuffer.clear();
  }

  var i = 0;
  while (i < lines.length) {
    final raw = lines[i];
    final trimmed = raw.trim();

    if (trimmed.isEmpty) {
      flushPara();
      i++;
      continue;
    }

    // Fenced code block
    if (trimmed.startsWith('```')) {
      flushPara();
      final codeLines = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        codeLines.add(lines[i]);
        i++;
      }
      blocks.add(_MdCodeBlock(codeLines.join('\n')));
      i++;
      continue;
    }

    // Markdown table
    if (trimmed.contains('|') &&
        i + 1 < lines.length &&
        _isTableSeparator(lines[i + 1])) {
      flushPara();
      final headers = _splitTableRow(trimmed);
      i += 2;
      final rows = <List<String>>[];
      while (i < lines.length) {
        final rowLine = lines[i].trim();
        if (rowLine.isEmpty || !rowLine.contains('|')) break;
        rows.add(_splitTableRow(rowLine));
        i++;
      }
      blocks.add(_MdTable(headers, rows));
      continue;
    }

    // Horizontal rule
    if (RegExp(r'^[-*_]{3,}$').hasMatch(trimmed)) {
      flushPara();
      blocks.add(_MdDivider());
      i++;
      continue;
    }

    // Subheading
    final hMatch = RegExp(r'^(#{1,6})\s+(.+?)\s*#*$').firstMatch(trimmed);
    if (hMatch != null) {
      flushPara();
      final level = hMatch.group(1)!.length;
      final text = hMatch.group(2)!.replaceAll('**', '').trim();
      blocks.add(_MdHeading(text, level));
      i++;
      continue;
    }

    // Blockquote
    if (trimmed.startsWith('>')) {
      flushPara();
      final quoteLines = <String>[];
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        quoteLines.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
        i++;
      }
      blocks.add(_MdQuote(quoteLines.join(' ')));
      continue;
    }

    // Unordered list item
    final bulletMatch = RegExp(r'^(\s*)[-*+•]\s+(.+)$').firstMatch(raw);
    if (bulletMatch != null) {
      flushPara();
      final indent = bulletMatch.group(1)!.length >= 2;
      blocks.add(_MdBullet(bulletMatch.group(2)!.trim(), indent: indent));
      i++;
      continue;
    }

    // Ordered list item
    final numMatch = RegExp(r'^(\s*)(\d+)[.)]\s+(.+)$').firstMatch(raw);
    if (numMatch != null) {
      flushPara();
      final indent = numMatch.group(1)!.length >= 2;
      final num = int.tryParse(numMatch.group(2)!);
      blocks.add(
        _MdBullet(numMatch.group(3)!.trim(), number: num, indent: indent),
      );
      i++;
      continue;
    }

    paraBuffer.add(trimmed);
    i++;
  }

  flushPara();
  return blocks;
}

class _RichInlineText extends StatefulWidget {
  const _RichInlineText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_RichInlineText> createState() => _RichInlineTextState();
}

class _RichInlineTextState extends State<_RichInlineText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _RichInlineText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      for (final r in _recognizers) {
        r.dispose();
      }
      _recognizers.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final spans = _parseInlineSpans(context, widget.text, widget.style);
    return Text.rich(TextSpan(style: widget.style, children: spans));
  }

  static final RegExp _tokenPattern = RegExp(
    r'(\[([^\]]+)\]\((https?://[^\s)]+)\))|'
    r'(`([^`]+)`)|'
    r'(\*\*(.+?)\*\*)|'
    r'(__(.+?)__)|'
    r'(?<!\*)\*([^*\n]+)\*(?!\*)|'
    r'(https?://[^\s<>()]+)',
  );

  List<InlineSpan> _parseInlineSpans(
    BuildContext context,
    String input,
    TextStyle baseStyle,
  ) {
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _tokenPattern.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: input.substring(cursor, match.start)));
      }

      final mdLinkLabel = match.group(2);
      final mdLinkUrl = match.group(3);
      final codeText = match.group(5);
      final boldText = match.group(7) ?? match.group(9);
      final italicText = match.group(10);
      final bareUrl = match.group(11);

      if (mdLinkLabel != null && mdLinkUrl != null) {
        spans.add(_linkSpan(context, mdLinkLabel, mdLinkUrl, baseStyle));
      } else if (bareUrl != null) {
        final cleaned = bareUrl.replaceFirst(RegExp(r'[.,;:!?]+$'), '');
        final trailing = bareUrl.substring(cleaned.length);
        spans.add(_linkSpan(context, cleaned, cleaned, baseStyle));
        if (trailing.isNotEmpty) spans.add(TextSpan(text: trailing));
      } else if (codeText != null) {
        spans.add(
          TextSpan(
            text: ' $codeText ',
            style: baseStyle.copyWith(
              fontFamily: 'monospace',
              fontSize: (baseStyle.fontSize ?? 14) - 1,
              backgroundColor: AppColors.neutralSurface,
              color: AppColors.ink,
            ),
          ),
        );
      } else if (boldText != null) {
        spans.add(
          TextSpan(
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            children: _parseInlineSpans(
              context,
              boldText,
              baseStyle.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        );
      } else if (italicText != null) {
        spans.add(
          TextSpan(
            text: italicText,
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor)));
    }
    return spans;
  }

  TextSpan _linkSpan(
    BuildContext context,
    String label,
    String url,
    TextStyle baseStyle,
  ) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () => openExternalWebsite(context, url);
    _recognizers.add(recognizer);
    return TextSpan(
      text: label,
      recognizer: recognizer,
      style: baseStyle.copyWith(
        color: AppColors.green,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
        decorationColor: AppColors.green.withValues(alpha: 0.45),
      ),
    );
  }
}
