import '../../../core/network/api_exceptions.dart';

class ModuleItem {
  const ModuleItem({
    required this.idModule,
    required this.nomModule,
    required this.coefficient,
    required this.idFiliere,
    required this.nomFiliere,
    required this.idProfesseur,
    required this.nomProfesseur,
  });

  final int idModule;
  final String nomModule;
  final double coefficient;
  final int? idFiliere;
  final String? nomFiliere;
  final int? idProfesseur;
  final String? nomProfesseur;

  factory ModuleItem.fromJson(Map<String, dynamic> json) {
    final idModule = json['idModule'] ?? json['id'];
    final nomModule = json['nomModule'] ?? json['nom'];
    final coefficient = json['coefficient'];

    final filiereObj = json['filiere'];
    final idFiliere =
        json['idFiliere'] ??
        (filiereObj is Map ? filiereObj['idFiliere'] : null);
    final nomFiliere =
        json['nomFiliere'] ??
        (filiereObj is Map ? filiereObj['nomFiliere'] : null);

    final profObj = json['professeur'];
    final idProfesseur =
        json['idProfesseur'] ??
        (profObj is Map ? profObj['idProfesseur'] : null);
    final nomProfesseur =
        json['nomProfesseur'] ??
        (profObj is Map
            ? (profObj['nom'] != null
                ? '${profObj['prenom'] ?? ''} ${profObj['nom']}'.trim()
                : profObj['nomProfesseur'])
            : null);

    if (idModule is! int ||
        nomModule is! String ||
        coefficient is! num ||
        (idFiliere != null && idFiliere is! int) ||
        (nomFiliere != null && nomFiliere is! String) ||
        (idProfesseur != null && idProfesseur is! int) ||
        (nomProfesseur != null && nomProfesseur is! String)) {
      throw const ApiFormatException(
        'Les données du module ne correspondent pas au format attendu.',
      );
    }

    return ModuleItem(
      idModule: idModule,
      nomModule: nomModule,
      coefficient: coefficient.toDouble(),
      idFiliere: idFiliere as int?,
      nomFiliere: nomFiliere as String?,
      idProfesseur: idProfesseur as int?,
      nomProfesseur: nomProfesseur as String?,
    );
  }
}
