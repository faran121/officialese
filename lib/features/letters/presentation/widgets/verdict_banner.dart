import 'package:flutter/material.dart';

import '../../domain/entities/urgency_tier.dart';
import 'urgency_badge.dart';

/// The calm verdict that leads every result: tier tone first, then the one
/// plain sentence. Large type — this is read by anxious people.
class VerdictBanner extends StatelessWidget {
  const VerdictBanner({
    required this.tier,
    required this.verdictSummary,
    super.key,
  });

  final UrgencyTier tier;
  final String verdictSummary;

  @override
  Widget build(BuildContext context) {
    final style = urgencyStyle(context, tier);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(style.icon, color: style.foreground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  style.label,
                  style: textTheme.titleSmall?.copyWith(
                    color: style.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            verdictSummary,
            style: textTheme.titleLarge?.copyWith(color: style.foreground),
          ),
        ],
      ),
    );
  }
}
