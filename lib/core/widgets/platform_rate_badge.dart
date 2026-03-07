import 'package:flutter/material.dart';
import 'package:remindskuyy/core/constants/platform_catalog.dart';

class PlatformRateBadge extends StatelessWidget {
  const PlatformRateBadge({
    super.key,
    required this.rate,
    this.platform,
    this.showPlatformName = false,
    this.compact = false,
  });

  final double rate;
  final String? platform;
  final bool showPlatformName;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasRate = rate > 0;
    final foregroundColor = hasRate
        ? colorScheme.tertiary
        : colorScheme.onSurfaceVariant;
    final backgroundColor = hasRate
        ? colorScheme.tertiary.withValues(alpha: 0.16)
        : colorScheme.surfaceContainerHigh;
    final borderColor = hasRate
        ? colorScheme.tertiary.withValues(alpha: 0.28)
        : colorScheme.outlineVariant.withValues(alpha: 0.88);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 7 : 8,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.percent_rounded,
            size: compact ? 15 : 16,
            color: foregroundColor,
          ),
          const SizedBox(width: 6),
          Text(
            _buildLabel(),
            style: textTheme.labelMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _buildLabel() {
    final formattedRate = PlatformCatalog.formatRate(rate);
    final trimmedPlatform = platform?.trim();

    if (showPlatformName &&
        trimmedPlatform != null &&
        trimmedPlatform.isNotEmpty) {
      return '$trimmedPlatform • $formattedRate';
    }

    if (compact) {
      return formattedRate;
    }

    return 'Biaya $formattedRate';
  }
}
