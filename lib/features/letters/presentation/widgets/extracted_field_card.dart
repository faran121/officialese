import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/extracted_field.dart';

/// Shows an extracted deadline or amount together with the exact
/// original-language snippet it came from — the user can always verify the
/// value against their own letter. Low-confidence values are explicitly
/// flagged as unconfirmed, never presented as fact.
class ExtractedFieldCard extends StatelessWidget {
  const ExtractedFieldCard({required this.field, super.key});

  final ExtractedField field;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDeadline = field.fieldType == ExtractedFieldType.deadline;
    final date = isDeadline ? field.dateValue : null;
    final daysLeft = date?.difference(DateTime.now()).inDays;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isDeadline ? Icons.schedule : Icons.payments_outlined,
                  size: 18,
                  color: cs.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  isDeadline ? 'Deadline' : 'Amount',
                  style: textTheme.titleSmall,
                ),
                const Spacer(),
                if (daysLeft != null && !field.isLowConfidence)
                  Text(
                    daysLeft < 0
                        ? 'passed'
                        : daysLeft == 0
                        ? 'today'
                        : '$daysLeft days left',
                    style: textTheme.labelMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(field.value, style: textTheme.headlineSmall),
            if (field.isLowConfidence) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.help_outline, size: 16, color: cs.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "We couldn't confirm this with confidence — please "
                      'check the highlighted part of your letter yourself.',
                      style: textTheme.bodySmall?.copyWith(color: cs.error),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'From your letter',
                    style: textTheme.labelSmall?.copyWith(
                      color: cs.mutedSurface(160),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '"${field.sourceSnippet}"',
                    style: textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
