import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/cases/data/repositories/case_link_repository_impl.dart';
import 'package:officialese/features/cases/domain/entities/case_link.dart';
import 'package:officialese/features/cases/domain/repositories/case_link_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

CaseLink _link(String a, String b) => CaseLink(
  documentIdA: a,
  documentIdB: b,
  relationship: CaseRelationship.sameCase,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, buildRepo)
      in <(String, Future<CaseLinkRepository> Function())>[
        ('InMemory', () async => InMemoryCaseLinkRepository()),
        (
          'SharedPreferences',
          () async {
            SharedPreferences.setMockInitialValues({});
            return SharedPreferencesCaseLinkRepository(
              await SharedPreferences.getInstance(),
            );
          },
        ),
      ]) {
    group('$name CaseLinkRepository', () {
      test('saves links and dedupes undirected pairs (A-B == B-A)', () async {
        final repo = await buildRepo();

        await repo.save(_link('a', 'b'));
        await repo.save(_link('b', 'a')); // same undirected pair
        await repo.save(_link('a', 'c'));

        final all = await repo.loadAll();
        expect(all, hasLength(2));
      });
    });
  }
}
