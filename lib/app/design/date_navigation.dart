import 'package:flutter/material.dart';

import 'tokens.dart';

/// Physical `< label >` controls stay unmirrored while their label stays RTL.
/// In Persian «>» (right) goes to the previous period and «<» (left) to the next.
final class DateNavigation extends StatelessWidget {
  const DateNavigation({
    required this.label,
    required this.previousTooltip,
    required this.nextTooltip,
    required this.onPrevious,
    required this.onNext,
    this.trailing,
    super.key,
  });

  final String label;
  final String previousTooltip;
  final String nextTooltip;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      children: [
        // Persian reads right to left: "next" is on the left with «<».
        IconButton(
          tooltip: nextTooltip,
          onPressed: onNext,
          icon: const Icon(
            Icons.chevron_left,
            textDirection: TextDirection.ltr,
          ),
        ),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          ),
        ),
        IconButton(
          tooltip: previousTooltip,
          onPressed: onPrevious,
          icon: const Icon(
            Icons.chevron_right,
            textDirection: TextDirection.ltr,
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
