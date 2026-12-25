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
    final idModule = json['idModule'];
    final nomModule = json['nomModule'];
    final coefficient = json['coefficient'];
    final idFiliere = json['idFiliere'];
    final nomFiliere = json['nomFiliere'];
    final idProfesseur = json['idProfesseur'];
    final nomProfesseur = json['nomProfesseur'];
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
