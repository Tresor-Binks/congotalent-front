const _months = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

String dateLabel(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String timeAgo(DateTime d, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(d);
  if (diff.inMinutes < 1) return 'à l’instant';
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
  return dateLabel(d);
}

String money(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u202F');
    b.write(s[i]);
  }
  return b.toString();
}

/// `null` si aucun salaire n'est renseigné.
String? salaryLabel(int? min, int? max) {
  if (min != null && max != null && min != max) return '${money(min)} – ${money(max)} FCFA';
  final v = min ?? max;
  return v == null ? null : '${money(v)} FCFA';
}

String fileSize(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).round()} Ko'
    : '${(bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',')} Mo';
