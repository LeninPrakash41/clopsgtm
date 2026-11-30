import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

enum ReportCategoryTone { mint, blue, violet, peach, amber }

class ReportCategoryStyle {
  const ReportCategoryStyle({
    required this.title,
    required this.icon,
    required this.tone,
  });

  final String title;
  final IconData icon;
  final ReportCategoryTone tone;

  Color get iconBackground => switch (tone) {
    ReportCategoryTone.mint => AppColors.mintTint,
    ReportCategoryTone.blue => AppColors.blueTint,
    ReportCategoryTone.violet => const Color(0xFFF2EFFB),
    ReportCategoryTone.peach => const Color(0xFFFFF3EB),
    ReportCategoryTone.amber => AppColors.warningSurface,
  };

  Color get iconColor => switch (tone) {
    ReportCategoryTone.mint => AppColors.green,
    ReportCategoryTone.blue => const Color(0xFF557EA7),
    ReportCategoryTone.violet => const Color(0xFF7861AD),
    ReportCategoryTone.peach => const Color(0xFFBD7955),
    ReportCategoryTone.amber => AppColors.warningText,
  };
}

class CategorizedReportSection {
  const CategorizedReportSection({
    required this.rawTitle,
    required this.category,
    required this.markdownBody,
  });

  final String rawTitle;
  final ReportCategoryStyle category;
  final String markdownBody;
}

/// Port of Web `categorizeReport` + `reportCategory` (`app/page.tsx`).
abstract final class ReportSectionParser {
  static final RegExp _headingHashes = RegExp(r'^#{1,6}\s+(.+?)\s*#*$');
  static final RegExp _headingBold = RegExp(r'^\*\*(.{3,90}?)\*\*:?\s*$');
  static final RegExp _leadingNumber = RegExp(r'^\d+[.)]\s*');

  static List<CategorizedReportSection> parse(String text) {
    final rawSections = <({String title, List<String> lines})>[];
    var currentTitle = 'Executive summary';
    var currentLines = <String>[];

    for (final raw in text.split(RegExp(r'\r?\n'))) {
      final trimmed = raw.trim();
      final match =
          _headingHashes.firstMatch(trimmed) ??
          _headingBold.firstMatch(trimmed);
      if (match != null) {
        if (currentLines.any((line) => line.trim().isNotEmpty)) {
          rawSections.add((title: currentTitle, lines: currentLines));
        }
        currentTitle = match
            .group(1)!
            .replaceFirst(_leadingNumber, '')
            .replaceAll('**', '')
            .replaceFirst(RegExp(r':$'), '')
            .trim();
        if (currentTitle.isEmpty) currentTitle = 'Research findings';
        currentLines = <String>[];
      } else {
        currentLines.add(raw);
      }
    }
    if (currentLines.any((line) => line.trim().isNotEmpty)) {
      rawSections.add((title: currentTitle, lines: currentLines));
    }

    if (rawSections.isEmpty) {
      return [
        CategorizedReportSection(
          rawTitle: 'Research findings',
          category: categorize('Research findings'),
          markdownBody: text.trim(),
        ),
      ];
    }

    return rawSections
        .map(
          (section) => CategorizedReportSection(
            rawTitle: section.title,
            category: categorize(section.title),
            markdownBody: section.lines.join('\n').trim(),
          ),
        )
        .toList(growable: false);
  }

  static ReportCategoryStyle categorize(String title) {
    final value = title.toLowerCase();
    if (RegExp(r'company|offer|overview|executive|summary').hasMatch(value)) {
      final isSummary = RegExp(r'summary|overview').hasMatch(value);
      return ReportCategoryStyle(
        title: isSummary ? 'Executive summary' : 'Company & offer',
        icon: Icons.apartment_rounded,
        tone: ReportCategoryTone.mint,
      );
    }
    if (RegExp(r'ideal|customer|audience|persona|buyer|icp').hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'Ideal customer profile',
        icon: Icons.people_outline_rounded,
        tone: ReportCategoryTone.blue,
      );
    }
    if (RegExp(
      r'position|differenti|message|value proposition',
    ).hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'Positioning & differentiation',
        icon: Icons.track_changes_rounded,
        tone: ReportCategoryTone.violet,
      );
    }
    if (RegExp(r'compet|market|category|signal|landscape').hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'Market & competitors',
        icon: Icons.show_chart_rounded,
        tone: ReportCategoryTone.peach,
      );
    }
    if (RegExp(
      r'launch|growth|go.to.market|channel|recommend|action|experiment',
    ).hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'GTM actions',
        icon: Icons.trending_up_rounded,
        tone: ReportCategoryTone.mint,
      );
    }
    if (RegExp(r'risk|assumption|caveat|validate').hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'Risks & assumptions',
        icon: Icons.verified_user_outlined,
        tone: ReportCategoryTone.amber,
      );
    }
    if (RegExp(r'source|citation|reference').hasMatch(value)) {
      return const ReportCategoryStyle(
        title: 'Sources & evidence',
        icon: Icons.public_rounded,
        tone: ReportCategoryTone.blue,
      );
    }
    return ReportCategoryStyle(
      title: title,
      icon: Icons.menu_book_outlined,
      tone: ReportCategoryTone.violet,
    );
  }
}
