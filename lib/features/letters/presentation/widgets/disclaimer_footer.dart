import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Carried by every result screen, without exception.
class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        'This is a plain-language explanation to help you understand your '
        'letter. It is not legal or tax advice. For complex or high-stakes '
        'matters, consult a qualified professional.',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: cs.mutedSurface(150)),
        textAlign: TextAlign.center,
      ),
    );
  }
}
