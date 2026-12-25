abstract final class ProfesseurFormValidator {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? username(String? value) {
    final username = value?.trim() ?? '';
    if (username.isEmpty) return 'Le nom d’utilisateur est obligatoire.';
    if (username.length < 3 || username.length > 50) {
      return 'Le nom d’utilisateur doit contenir de 3 à 50 caractères.';
    }
    return null;
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.trim().isEmpty) return 'Le mot de passe est obligatoire.';
    if (password.length < 8 || password.length > 100) {
      return 'Le mot de passe doit contenir de 8 à 100 caractères.';
    }
    return null;
  }

  static String? requiredName(String? value, String label) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return '$label est obligatoire.';
    if (name.length > 100) return '$label ne doit pas dépasser 100 caractères.';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'L’email est obligatoire.';
    if (email.length > 255) {
      return 'L’email ne doit pas dépasser 255 caractères.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Saisissez une adresse email valide.';
    }
    return null;
  }

  static String? specialite(String? value) {
    final specialite = value?.trim() ?? '';
    if (specialite.isEmpty) return 'La spécialité est obligatoire.';
    if (specialite.length > 100) {
      return 'La spécialité ne doit pas dépasser 100 caractères.';
    }
    return null;
  }
}
