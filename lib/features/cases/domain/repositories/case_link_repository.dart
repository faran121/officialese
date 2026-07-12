import '../entities/case_link.dart';

/// Persistence boundary for confirmed case links.
abstract interface class CaseLinkRepository {
  Future<List<CaseLink>> loadAll();
  Future<void> save(CaseLink link);
}
