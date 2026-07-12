import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../domain/entities/paywall_package.dart';
import '../controllers/paywall_controller.dart';

/// Pro upgrade screen. Shown whenever a free-tier limit is hit (monthly scan
/// cap, a Pro-only explanation language) or opened directly from Settings.
class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPro = ref.watch(isProProvider).value ?? false;
    final packages = ref.watch(paywallPackagesProvider);
    final purchaseState = ref.watch(paywallControllerProvider);

    ref.listen(paywallControllerProvider, (previous, next) {
      if (next?.hasValue == true && previous?.isLoading == true) {
        // A purchase or restore just completed successfully.
        if (context.mounted && (ref.read(isProProvider).value ?? false)) {
          Navigator.of(context).maybePop();
        }
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Officialese Pro')),
      body: isPro
          ? const _AlreadyProBody()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const _BenefitsList(),
                const SizedBox(height: 24),
                packages.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => const _PackagesUnavailable(),
                  data: (available) => Column(
                    children: [
                      for (final package in available)
                        _PackageTile(
                          package: package,
                          loading: purchaseState is AsyncLoading,
                          onTap: () => ref
                              .read(paywallControllerProvider.notifier)
                              .purchase(package.id),
                        ),
                    ],
                  ),
                ),
                if (purchaseState case AsyncError(:final error)) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Something went wrong: $error',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: purchaseState is AsyncLoading
                        ? null
                        : () => ref
                              .read(paywallControllerProvider.notifier)
                              .restore(),
                    child: const Text('Restore purchases'),
                  ),
                ),
              ],
            ),
    );
  }
}

class _AlreadyProBody extends StatelessWidget {
  const _AlreadyProBody();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium, size: 56, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              "You're on Officialese Pro",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Unlimited scans, reply drafting, reminders, the case '
              'timeline, and every explanation language are unlocked.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitsList extends StatelessWidget {
  const _BenefitsList();

  static const _benefits = [
    (Icons.all_inclusive, 'Unlimited letter scans every month'),
    (Icons.edit_note, 'Reply drafting in the letter\'s own language'),
    (Icons.notifications_active, 'Deadline reminders'),
    (Icons.account_tree_outlined, 'The full case timeline'),
    (Icons.translate, 'Every explanation language'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upgrade to Pro',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        for (final (icon, label) in _benefits)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Icon(icon, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(label)),
              ],
            ),
          ),
      ],
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.package,
    required this.loading,
    required this.onTap,
  });

  final PaywallPackage package;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(package.title),
        subtitle: Text(package.periodLabel),
        trailing: Text(
          package.priceLabel,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        onTap: loading ? null : onTap,
      ),
    );
  }
}

class _PackagesUnavailable extends StatelessWidget {
  const _PackagesUnavailable();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        "Pricing couldn't be loaded right now. Please try again shortly.",
        style: TextStyle(color: cs.mutedSurface(180)),
        textAlign: TextAlign.center,
      ),
    );
  }
}
