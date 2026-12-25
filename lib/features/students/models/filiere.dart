import '../../../core/network/api_exceptions.dart';

class Filiere {
  const Filiere({
    required this.idFiliere,
    required this.codeFiliere,
    required this.nomFiliere,
  });

  final int idFiliere;
  final String codeFiliere;
  final String nomFiliere;

  factory Filiere.fromJson(Map<String, dynamic> json) {
    final id = json['idFiliere'];
    final code = json['codeFiliere'];
    final name = json['nomFiliere'];
    if (id is! int || code is! String || name is! String) {
      throw const ApiFormatException(
        'Les données de filière reçues ne correspondent pas au format attendu.',
      );
    }

    return Filiere(idFiliere: id, codeFiliere: code, nomFiliere: name);
  }
}
