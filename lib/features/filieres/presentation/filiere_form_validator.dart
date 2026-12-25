import '../../students/models/filiere.dart';

abstract final class FiliereFormValidator {
  static String? code(
    String? value, {
    required List<Filiere> existingFilieres,
    int? editingId,
  }) {
    final code = value?.trim() ?? '';
    if (code.isEmpty) return 'Le code de la filière est obligatoire.';
    if (code.length > 50) {
      return 'Le code de la filière ne doit pas dépasser 50 caractères.';
    }
    final normalizedCode = code.toUpperCase();
    final duplicate = existingFilieres.any(
      (filiere) =>
          filiere.idFiliere != editingId &&
          filiere.codeFiliere.trim().toUpperCase() == normalizedCode,
    );
    if (duplicate) return 'Ce code de filière est déjà utilisé.';
    return null;
  }

  static String? name(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Le nom de la filière est obligatoire.';
    if (name.length > 150) {
      return 'Le nom de la filière ne doit pas dépasser 150 caractères.';
    }
    return null;
  }
}
