import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/billing/data/repositories/scan_usage_repository_impl.dart';
import 'package:officialese/features/billing/domain/entities/scan_usage.dart';
import 'package:officialese/features/billing/domain/repositories/scan_usage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, buildRepo)
      in <(String, Future<ScanUsageRepository> Function())>[
        ('InMemory', () async => InMemoryScanUsageRepository()),
        (
          'SharedPreferences',
          () async {
            SharedPreferences.setMockInitialValues({});
            return SharedPreferencesScanUsageRepository(
              await SharedPreferences.getInstance(),
            );
          },
        ),
      ]) {
    group('$name ScanUsageRepository', () {
      test('starts at zero for a month with no prior save', () async {
        final repo = await buildRepo();
        final usage = await repo.loadFor(DateTime(2026, 7, 12));
        expect(usage.count, 0);
        expect(usage.month, DateTime(2026, 7));
      });

      test('saves and reloads the count for the same month', () async {
        final repo = await buildRepo();
        await repo.save(ScanUsage(month: DateTime(2026, 7, 1), count: 3));
        final usage = await repo.loadFor(DateTime(2026, 7, 20));
        expect(usage.count, 3);
      });

      test(
        'a new calendar month starts at zero — the cap never carries over',
        () async {
          final repo = await buildRepo();
          await repo.save(ScanUsage(month: DateTime(2026, 7, 1), count: 5));
          final usage = await repo.loadFor(DateTime(2026, 8, 1));
          expect(usage.count, 0);
        },
      );
    });
  }
}
