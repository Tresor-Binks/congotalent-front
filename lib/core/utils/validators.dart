String? required_(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Ce champ est obligatoire.' : null;

String? email(String? v) {
  if (required_(v) != null) return required_(v);
  return RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v!.trim())
      ? null
      : 'Saisissez une adresse e-mail valide.';
}

String? phone(String? v) {
  if (required_(v) != null) return required_(v);
  final digits = v!.replaceAll(RegExp(r'[\s+().-]'), '');
  return RegExp(r'^\d{9,15}$').hasMatch(digits) ? null : 'Exemple : +242 06 123 45 67';
}

String? password(String? v) {
  if (v == null || v.length < 8) return '8 caractères minimum.';
  if (!RegExp(r'[A-Z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
    return 'Ajoutez au moins une majuscule et un chiffre.';
  }
  return null;
}

/// Montant facultatif en FCFA.
String? amount(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  final n = parseAmount(v);
  return n == null || n <= 0 ? 'Montant invalide.' : null;
}

int? parseAmount(String v) => int.tryParse(v.replaceAll(RegExp(r'\s'), ''));
