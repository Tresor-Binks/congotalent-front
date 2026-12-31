// Recherche et filtres (Dart pur, testable).

import '../../data/models/models.dart';

String fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll('’', "'");

class PostFilter {
  const PostFilter({
    this.query = '',
    this.type,
    this.sector,
    this.city,
    this.location = '',
    this.contract,
    this.experience,
    this.salaryMin,
    this.salaryMax,
    this.maxAgeDays,
  });

  final String query, location;
  final PostType? type;
  final String? sector, city, contract, experience;
  final int? salaryMin, salaryMax, maxAgeDays;

  /// Nombre de critères actifs, hors mots-clés.
  int get activeCount => [type, sector, city, contract, experience, salaryMin, salaryMax, maxAgeDays]
          .where((v) => v != null)
          .length +
      (location.isEmpty ? 0 : 1);

  PostFilter withQuery(String q) => PostFilter(
      query: q,
      type: type,
      sector: sector,
      city: city,
      location: location,
      contract: contract,
      experience: experience,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      maxAgeDays: maxAgeDays);

  bool matches(Post p, {String authorName = '', DateTime? now}) {
    if (query.trim().isNotEmpty) {
      final haystack = fold([
        p.title,
        p.description,
        p.sector,
        p.city,
        p.employerName,
        authorName,
        ...p.skills,
      ].join(' '));
      if (!fold(query).trim().split(RegExp(r'\s+')).every(haystack.contains)) return false;
    }
    if (type != null && p.type != type) return false;
    if (sector != null && p.sector != sector) return false;
    if (city != null && p.city != city) return false;
    if (location.trim().isNotEmpty &&
        !fold('${p.location} ${p.city} ${p.mobility}').contains(fold(location.trim()))) {
      return false;
    }
    if (contract != null && p.contract != contract) return false;
    if (experience != null && p.experience != experience) return false;
    // Salaire : la fourchette de l'annonce doit croiser la fourchette demandée.
    if (salaryMin != null || salaryMax != null) {
      final low = p.salaryMin ?? p.salaryMax;
      final high = p.salaryMax ?? p.salaryMin;
      if (low == null || high == null) return false;
      if (salaryMin != null && high < salaryMin!) return false;
      if (salaryMax != null && low > salaryMax!) return false;
    }
    if (maxAgeDays != null &&
        (now ?? DateTime.now()).difference(p.createdAt).inHours > maxAgeDays! * 24) {
      return false;
    }
    return true;
  }
}
