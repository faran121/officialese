import '../entities/case_link.dart';

/// Persistence boundary for confirmed case links.
abstract interface class CaseLinkRepository {
  Future<List<CaseLink>> loadAll();
  Future<void> save(CaseLink link);

  /// Removes every link touching [documentId] — used when a single letter
  /// is deleted, so no dangling link survives pointing at a document that
  /// no longer exists.
  Future<void> deleteInvolving(String documentId);

  /// Removes every stored link — used by "delete all my data".
  Future<void> deleteAll();
}
