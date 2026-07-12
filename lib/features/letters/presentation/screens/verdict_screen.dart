import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failure.dart';
import '../../../cases/presentation/widgets/case_suggestion_banner.dart';
import '../../../replies/presentation/controllers/reply_controller.dart';
import '../../domain/entities/analyzed_letter.dart';
import '../controllers/letter_session_controller.dart';
import '../widgets/action_checklist.dart';
import '../widgets/disclaimer_footer.dart';
import '../widgets/extracted_field_card.dart';
import '../widgets/verdict_banner.dart';

/// The core result UI: calm verdict first, then deadline/amount with their
/// source snippets, the honest consequence, and the ordered checklist.
/// Handles loading ("reading your letter") and the cautious error path.
class VerdictScreen extends ConsumerWidget {
  const VerdictScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      letterSessionControllerProvider.select((s) => s.current),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Your letter, explained')),
      body: switch (current) {
        null => const _EmptyBody(),
        AsyncValue(isLoading: true) => const _LoadingBody(),
        AsyncValue(:final error?) => _ErrorBody(error: error),
        AsyncValue(:final value?) => _VerdictBody(letter: value),
        _ => const _EmptyBody(),
      },
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            'Reading your letter…',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'This usually takes a few seconds.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.mutedSurface(160),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBody extends StatelessWidget {
  const _EmptyBody();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Scan a letter to see its explanation here.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Failures carry a user-safe message written in the data layer; anything
    // else gets the generic cautious line, never a raw exception string.
    final message = switch (error) {
      final Failure failure => failure.message,
      _ =>
        "We couldn't fully process this letter. Please try a clearer "
            'photo, or have the letter reviewed by someone you trust.',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 48, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              "We didn't want to guess",
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerdictBody extends ConsumerWidget {
  const _VerdictBody({required this.letter});

  final AnalyzedLetter letter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = letter.analysis;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        VerdictBanner(
          tier: analysis.urgencyTier,
          verdictSummary: analysis.verdictSummary,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                analysis.issuingBody +
                    (analysis.referenceNumber != null
                        ? ' · Ref ${analysis.referenceNumber}'
                        : ''),
                style: textTheme.bodySmall?.copyWith(
                  color: cs.mutedSurface(160),
                ),
              ),
            ),
            _LanguageSwitcher(current: analysis.explanationLanguage),
          ],
        ),
        const SizedBox(height: 8),
        Text(analysis.fullExplanation, style: textTheme.bodyLarge),
        if (analysis.professionalConsultationRecommended) ...[
          const SizedBox(height: 16),
          const _ConsultationBanner(),
        ],
        CaseSuggestionBanner(letterId: letter.id),
        for (final field in analysis.extractedFields) ...[
          const SizedBox(height: 16),
          ExtractedFieldCard(field: field),
        ],
        if (analysis.consequenceIfIgnored != null) ...[
          const SizedBox(height: 16),
          _ConsequenceCard(text: analysis.consequenceIfIgnored!),
        ],
        const SizedBox(height: 24),
        Text('What to do', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        ActionChecklist(steps: analysis.actionChecklist),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () {
            // Start each reply session fresh so a prior draft doesn't show.
            ref.read(replyControllerProvider.notifier).clear();
            context.push(AppRoutes.reply, extra: letter);
          },
          icon: const Icon(Icons.edit_note),
          label: const Text('Draft a reply'),
        ),
        const DisclaimerFooter(),
      ],
    );
  }
}

class _LanguageSwitcher extends ConsumerWidget {
  const _LanguageSwitcher({required this.current});

  final String current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPro = ref.watch(isProProvider).value ?? false;

    return PopupMenuButton<String>(
      tooltip: 'Explain in another language',
      onSelected: (language) {
        final isProOnly = AppConstants.proExplanationLanguages.contains(
          language,
        );
        if (isProOnly && !isPro) {
          context.push(AppRoutes.paywall);
          return;
        }
        ref.read(letterSessionControllerProvider.notifier).reExplain(language);
      },
      itemBuilder: (context) => [
        for (final code in AppConstants.allExplanationLanguages)
          PopupMenuItem(
            value: code,
            enabled: code != current,
            child: Row(
              children: [
                Text(AppConstants.explanationLanguageNames[code] ?? code),
                if (AppConstants.proExplanationLanguages.contains(code) &&
                    !isPro) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: Theme.of(context).colorScheme.mutedSurface(180),
                  ),
                ],
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.translate, size: 18),
          const SizedBox(width: 4),
          Text(AppConstants.explanationLanguageNames[current] ?? current),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }
}

class _ConsultationBanner extends StatelessWidget {
  const _ConsultationBanner();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gavel_outlined, color: cs.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This is a high-stakes matter. Alongside the steps below, we '
              'recommend consulting a qualified professional.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsequenceCard extends StatelessWidget {
  const _ConsequenceCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('If you ignore this', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(text, style: textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
