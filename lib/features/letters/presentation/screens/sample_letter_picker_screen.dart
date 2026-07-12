import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../domain/entities/letter_upload.dart';
import '../controllers/letter_session_controller.dart';

/// Lists the bundled sample letters (the calibration seed set) so the whole
/// scan -> verdict flow is usable while running mock-first.
class SampleLetterPickerScreen extends ConsumerWidget {
  const SampleLetterPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(seedLetterCatalogProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sample letters')),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              "The sample letters couldn't be loaded.",
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (letters) => letters.isEmpty
            ? const Center(child: Text('No sample letters bundled.'))
            : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: letters.length,
                itemBuilder: (context, index) {
                  final info = letters[index];
                  final cs = Theme.of(context).colorScheme;
                  return Card(
                    child: ListTile(
                      title: Text(info.title),
                      subtitle: Text(
                        '${info.language.toUpperCase()} · '
                        '${info.category.replaceAll('_', ' ')}',
                        style: TextStyle(color: cs.mutedSurface(160)),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        // Navigate first so the verdict screen shows its
                        // loading state while the engine reads the letter.
                        context.pushReplacement(AppRoutes.verdict);
                        ref
                            .read(letterSessionControllerProvider.notifier)
                            .analyze(
                              LetterUpload(
                                id: info.id,
                                source: LetterSource.fileUpload,
                              ),
                            );
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}
