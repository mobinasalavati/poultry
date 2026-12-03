import 'package:flutter/material.dart';

import '../app_strings.dart';
import 'tokens.dart';
import 'farm_card.dart';

/// A titled card grouping related information and actions.
final class Section extends StatelessWidget {
  const Section({
    required this.title,
    required this.children,
    this.enabled = true,
    this.onTitleTap,
    this.expanded,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Unavailable groups remain visible with an explanatory label.
  final bool enabled;

  /// Makes the title a button (with a chevron) for a collapsible group; the
  /// caller owns the open/closed state and shows or hides [children]. Null —
  /// every existing caller — leaves the title a plain [Text].
  final VoidCallback? onTitleTap;

  /// Which chevron the tappable title shows; only read with [onTitleTap].
  final bool? expanded;

  Widget _titleWidget() {
    final text = Text(
      enabled ? title : '$title${AppStrings.comingSoonSuffix}',
      style: AppTypography.title.copyWith(color: AppColors.ink),
    );
    final onTap = onTitleTap;
    if (onTap == null) return text;
    final isOpen = expanded ?? false;
    return Semantics(
      button: true,
      expanded: isOpen,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.targetMin),
          child: Row(
            children: [
              Expanded(child: text),
              Icon(
                isOpen ? Icons.expand_less : Icons.expand_more,
                color: AppColors.ink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _titleWidget(),
        const SizedBox(height: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: FarmCard(
          child: enabled ? content : Opacity(opacity: 0.4, child: content),
        ),
      ),
    );
  }
}
