import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/case_link.dart';
import '../../domain/repositories/case_link_repository.dart';

/// In-memory implementation, the provider's own default (mock-first wiring).
class InMemoryCaseLinkRepository implements CaseLinkRepository {
  final _links = <CaseLink>[];

  @override
  Future<List<CaseLink>> loadAll() async => List.unmodifiable(_links);

  @override
  Future<void> save(CaseLink link) async {
    if (_links.any((existing) => existing.sameEndpointsAs(link))) return;
    _links.add(link);
  }

  @override
  Future<void> deleteInvolving(String documentId) async {
    _links.removeWhere((link) => link.involves(documentId));
  }

  @override
  Future<void> deleteAll() async => _links.clear();
}

/// SharedPreferences-backed implementation, overridden in at app startup.
/// Case links hold only document ids and a relationship — no letter content.
class SharedPreferencesCaseLinkRepository implements CaseLinkRepository {
  SharedPreferencesCaseLinkRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'case_links.all';

  @override
  Future<List<CaseLink>> loadAll() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw) as List;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(_fromJson)
        .whereType<CaseLink>()
        .toList();
  }

  @override
  Future<void> save(CaseLink link) async {
    final all = await loadAll();
    if (all.any((existing) => existing.sameEndpointsAs(link))) return;
    await _write([...all, link]);
  }

  @override
  Future<void> deleteInvolving(String documentId) async {
    final all = await loadAll();
    await _write(all.where((link) => !link.involves(documentId)).toList());
  }

  @override
  Future<void> deleteAll() async => _prefs.remove(_key);

  Future<void> _write(List<CaseLink> links) async {
    await _prefs.setString(
      _key,
      jsonEncode([for (final l in links) _toJson(l)]),
    );
  }

  Map<String, dynamic> _toJson(CaseLink link) => {
    'a': link.documentIdA,
    'b': link.documentIdB,
    'relationship': link.relationship.wireName,
  };

  CaseLink? _fromJson(Map<String, dynamic> json) {
    final relationship = CaseRelationship.fromWireName(
      json['relationship'] as String? ?? '',
    );
    final a = json['a'] as String?;
    final b = json['b'] as String?;
    if (relationship == null || a == null || b == null) return null;
    return CaseLink(documentIdA: a, documentIdB: b, relationship: relationship);
  }
}
