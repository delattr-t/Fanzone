/// Règles des comptes : pseudo, email, et messages d'erreur lisibles.

/// Un pseudo : 3 à 20 caractères, minuscules, chiffres, point ou tiret bas.
/// Même règle que la contrainte `profiles_username_format` dans Supabase.
final _usernamePattern = RegExp(r'^[a-z0-9_.]{3,20}$');

String normalizeUsername(String raw) => raw.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');

bool validUsername(String raw) => _usernamePattern.hasMatch(normalizeUsername(raw));

bool looksLikeEmail(String raw) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(raw.trim());

/// Un code reçu par email : 6 chiffres (on tolère les espaces collés avec).
String? normalizeCode(String raw) {
  final digits = raw.replaceAll(RegExp(r'\s'), '');
  return RegExp(r'^\d{6}$').hasMatch(digits) ? digits : null;
}

/// Traduit les erreurs du service de comptes en phrases pour l'utilisateur.
String friendlyAuthError(Object error) {
  final m = error.toString().toLowerCase();
  if (m.contains('not authorized') || m.contains('not_authorized')) {
    return 'Les emails de connexion ne sont pas encore ouverts à tous pendant la bêta.';
  }
  if (m.contains('signups not allowed') || m.contains('user not found') || m.contains('otp_disabled')) {
    return 'Aucun compte avec cet email. Entre plutôt ton prénom pour commencer.';
  }
  if (m.contains('expired') || (m.contains('invalid') && (m.contains('token') || m.contains('otp') || m.contains('code')))) {
    return 'Code incorrect ou expiré. Demande-en un nouveau.';
  }
  if (m.contains('rate limit') || m.contains('429') || m.contains('too many') || m.contains('security purposes')) {
    return 'Trop de demandes d\'affilée. Réessaie dans quelques minutes.';
  }
  if (m.contains('already been registered') || m.contains('email_exists') || m.contains('already registered')) {
    return 'Cet email a déjà un compte. Connecte-toi plutôt avec « J\'ai déjà un compte ».';
  }
  if (m.contains('23505') || m.contains('duplicate key') || m.contains('profiles_username_key')) {
    return 'Ce pseudo est déjà pris.';
  }
  if (m.contains('socket') || m.contains('network') || m.contains('failed host lookup') || m.contains('clientexception')) {
    return 'Pas de connexion. Vérifie le réseau et réessaie.';
  }
  return 'Ça n\'a pas marché. Réessaie dans un instant.';
}
