import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/analyzed_letter.dart';
import '../controllers/letter_session_controller.dart';
import '../widgets/urgency_badge.dart';

/// Home / Scan a letter: a large, obvious capture entry point and the
/// recent letters below it.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(
      letterSessionControllerProvider.select((s) => s.recent),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Reminders',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.reminders),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _ScanCard(),
          const SizedBox(height: 24),
          Text(
            'Recent letters',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const _EmptyRecent()
          else
            for (final letter in recent) _RecentLetterTile(letter: letter),
        ],
      ),
    );
  }
}

class _ScanCard extends ConsumerWidget {
  const _ScanCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showScanSheet(context),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.document_scanner_outlined,
                size: 56,
                color: cs.onPrimaryContainer,
              ),
              const SizedBox(height: 12),
              Text(
                'Scan a letter',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Understand any official letter in seconds.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showScanSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        // Live capture needs the real backend; in mock-first mode the sample
        // letters are the supported path and the others say so honestly.
        final liveEnabled = ApiEndpoints.hasBackendConfig;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                subtitle: liveEnabled
                    ? null
                    : const Text('Available once the live backend is set up'),
                enabled: liveEnabled,
                onTap: () {},
              ),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: const Text('Choose a file or PDF'),
                subtitle: liveEnabled
                    ? null
                    : const Text('Available once the live backend is set up'),
                enabled: liveEnabled,
                onTap: () {},
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: const Text('Try a sample letter'),
                subtitle: const Text('22 realistic letters in 6 languages'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  GoRouter.of(context).push(AppRoutes.samples);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyRecent extends StatelessWidget {
  const _EmptyRecent();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'Letters you scan will appear here.',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: cs.mutedSurface(160)),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _RecentLetterTile extends ConsumerWidget {
  const _RecentLetterTile({required this.letter});

  final AnalyzedLetter letter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = letter.analysis;
    final deadline = analysis.deadline;
    final daysLeft = deadline?.dateValue?.difference(DateTime.now()).inDays;

    return Card(
      child: ListTile(
        title: Text(analysis.issuingBody),
        subtitle: Text(
          analysis.category.wireName.replaceAll('_', ' ') +
              (daysLeft != null && daysLeft >= 0
                  ? ' · $daysLeft days to deadline'
                  : ''),
        ),
        trailing: UrgencyBadge(tier: analysis.urgencyTier),
        onTap: () {
          ref.read(letterSessionControllerProvider.notifier).open(letter);
          context.push(AppRoutes.verdict);
        },
      ),
    );
  }
}
