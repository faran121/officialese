import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/analyzed_letter.dart';
import '../controllers/letter_session_controller.dart';
import '../widgets/urgency_badge.dart';

/// Home / Scan a letter: a large, obvious capture entry point and the
/// recent letters below it. Already-scanned letters, reminders, and the
/// case timeline all read from local storage, so they remain fully usable
/// offline — only NEW live capture needs a connection, and that's the only
/// thing the offline banner and scan-sheet gating below affect.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(
      letterSessionControllerProvider.select((s) => s.recent),
    );
    // Defaults to online while the first connectivity read is in flight, so
    // the banner doesn't flash on every cold start.
    final isOnline = ref.watch(isOnlineProvider).value ?? true;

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
      body: Column(
        children: [
          if (!isOnline) const _OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ScanCard(isOnline: isOnline),
                const SizedBox(height: 24),
                Text(
                  'Recent letters',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  const _EmptyRecent()
                else
                  for (final letter in recent)
                    _RecentLetterTile(letter: letter),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: cs.errorContainer,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, size: 16, color: cs.onErrorContainer),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              "You're offline — already-scanned letters, reminders, and "
              'the case timeline are still available.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onErrorContainer),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanCard extends ConsumerWidget {
  const _ScanCard({required this.isOnline});

  final bool isOnline;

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
        // Live capture needs both the real backend and a connection; in
        // mock-first mode (or offline) the sample letters are the supported
        // path and the others say so honestly rather than hanging.
        final liveEnabled = ApiEndpoints.hasBackendConfig && isOnline;
        final liveReason = !isOnline
            ? "Not available while you're offline"
            : 'Available once the live backend is set up';
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                subtitle: liveEnabled ? null : Text(liveReason),
                enabled: liveEnabled,
                onTap: () {},
              ),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: const Text('Choose a file or PDF'),
                subtitle: liveEnabled ? null : Text(liveReason),
                enabled: liveEnabled,
                onTap: () {},
              ),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: const Text('Try a sample letter'),
                subtitle: const Text(
                  '22 realistic letters in 6 languages · works offline',
                ),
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UrgencyBadge(tier: analysis.urgencyTier),
            IconButton(
              tooltip: 'Delete letter',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref),
            ),
          ],
        ),
        onTap: () {
          ref.read(letterSessionControllerProvider.notifier).open(letter);
          context.push(AppRoutes.verdict);
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this letter?'),
        content: const Text(
          'This removes it, its reminder, and any linked case connections. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(letterSessionControllerProvider.notifier)
          .deleteLetter(letter.id);
    }
  }
}
