import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/app_constants.dart';

/// Phase 0 placeholder for Home / Scan a letter. Phase 2 replaces the body
/// with capture/import entry points and the recent-letters list.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.document_scanner_outlined, size: 64, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              'Scan a letter',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Understand any official letter in seconds.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.mutedSurface(160)),
            ),
          ],
        ),
      ),
    );
  }
}
