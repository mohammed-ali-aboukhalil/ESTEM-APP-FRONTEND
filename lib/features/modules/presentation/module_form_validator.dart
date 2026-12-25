abstract final class ModuleFormValidator {
  static String? name(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Le nom du module est obligatoire.';
    if (name.length > 255) {
      return 'Le nom du module ne doit pas dépasser 255 caractères.';
    }
    return null;
  }

  static double? parseCoefficient(String? value) {
    final input = value?.trim().replaceAll(',', '.') ?? '';
    final coefficient = double.tryParse(input);
    if (coefficient == null || !coefficient.isFinite || coefficient <= 0) {
      return null;
    }
    return coefficient;
  }

  static String? coefficient(String? value) {
    if (parseCoefficient(value) == null) {
      return 'Le coefficient doit être un nombre positif.';
    }
    return null;
  }

  static String? filiere(int? idFiliere) {
    if (idFiliere == null || idFiliere <= 0) {
      return 'Sélectionnez une filière.';
    }
    return null;
  }

  static String? professeur(int? idProfesseur) {
    if (idProfesseur == null || idProfesseur <= 0) {
      return 'Sélectionnez un professeur.';
    }
    return null;
  }
}
