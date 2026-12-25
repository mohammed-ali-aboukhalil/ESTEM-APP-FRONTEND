import '../../../core/network/api_exceptions.dart';

class StudentAverage {
  const StudentAverage({
    required this.idStudent,
    required this.nomComplet,
    required this.moyenne,
    required this.statut,
  });

  final int idStudent;
  final String nomComplet;
  final double moyenne;
  final String statut;

  factory StudentAverage.fromJson(Map<String, dynamic> json) {
    final id = json['idStudent'];
    final fullName = json['nomComplet'];
    final average = json['moyenne'];
    final status = json['statut'];
    if (id is! int ||
        fullName is! String ||
        average is! num ||
        status is! String) {
      throw const ApiFormatException(
        'Les données de moyenne reçues ne correspondent pas au format attendu.',
      );
    }

    return StudentAverage(
      idStudent: id,
      nomComplet: fullName,
      moyenne: average.toDouble(),
      statut: status,
    );
  }
}
