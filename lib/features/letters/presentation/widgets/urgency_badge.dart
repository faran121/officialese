import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/urgency_tier.dart';

/// Maps a tier to its theme tokens and calm label, shared by the badge and
/// the verdict banner so every surface agrees.
({Color background, Color foreground, IconData icon, String label})
urgencyStyle(BuildContext context, UrgencyTier tier) {
  final urgency = Theme.of(context).extension<UrgencyColors>()!;
  return switch (tier) {
    UrgencyTier.routine => (
      background: urgency.routine,
      foreground: urgency.onRoutine,
      icon: Icons.check_circle_outline,
      label: 'Routine — no action needed',
    ),
    UrgencyTier.actionNeeded => (
      background: urgency.actionNeeded,
      foreground: urgency.onActionNeeded,
      icon: Icons.event_outlined,
      label: 'Action needed — not urgent',
    ),
    UrgencyTier.urgent => (
      background: urgency.urgent,
      foreground: urgency.onUrgent,
      icon: Icons.priority_high_rounded,
      label: 'Urgent — act now',
    ),
  };
}

/// Compact tier chip used on list tiles.
class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge({required this.tier, super.key});

  final UrgencyTier tier;

  @override
  Widget build(BuildContext context) {
    final style = urgencyStyle(context, tier);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.foreground),
          const SizedBox(width: 4),
          Text(
            style.label.split(' — ').first,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: style.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
