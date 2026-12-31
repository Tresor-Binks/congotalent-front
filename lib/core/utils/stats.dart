// Statistiques calculées à partir des données de l’application (Dart pur).

/// Périodes proposées ; `null` = toute la période.
const periods = <String, int?>{'7 j': 7, '30 j': 30, '90 j': 90, 'Tout': null};

/// Répartit des dates en [buckets] tranches égales couvrant les [days] derniers jours.
List<(String, int)> series(Iterable<DateTime> dates, int? days, {int buckets = 7, DateTime? now}) {
  final end = now ?? DateTime.now();
  final list = dates.toList();
  var span = days;
  if (span == null) {
    final oldest = list.fold(end, (a, b) => b.isBefore(a) ? b : a);
    span = end.difference(oldest).inDays + 1;
  }
  if (span < buckets) span = buckets;
  final width = span * 24 / buckets;
  final counts = List.filled(buckets, 0);
  for (final d in list) {
    final hours = end.difference(d).inMinutes / 60;
    if (hours < 0 || hours >= span * 24) continue;
    counts[buckets - 1 - (hours / width).floor().clamp(0, buckets - 1)]++;
  }
  return [
    for (var i = 0; i < buckets; i++)
      () {
        final d = end.subtract(Duration(hours: (width * (buckets - 1 - i)).round()));
        return ('${d.day}/${d.month}', counts[i]);
      }(),
  ];
}

Map<K, int> countBy<T, K>(Iterable<T> items, K Function(T) key) {
  final out = <K, int>{};
  for (final item in items) {
    out.update(key(item), (v) => v + 1, ifAbsent: () => 1);
  }
  return out;
}

/// Tri décroissant, pour les classements.
List<(String, int)> ranked(Map<String, int> map, [int max = 6]) =>
    (map.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2 - a.$2))
        .take(max)
        .toList();
