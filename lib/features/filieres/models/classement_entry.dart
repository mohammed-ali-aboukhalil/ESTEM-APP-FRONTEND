import '../../../core/network/api_exceptions.dart';

class ClassementEntry {
  const ClassementEntry({
    required this.idStudent,
    required this.nomComplet,
    required this.moyenne,
    required this.rang,
  });

  final int idStudent;
  final String nomComplet;
  final double moyenne;
  final int rang;

  factory ClassementEntry.fromJson(Map<String, dynamic> json) {
    final idStudent = json['idStudent'];
    final nomComplet = json['nomComplet'];
    final moyenne = json['moyenne'];
    final rang = json['rang'];
    if (idStudent is! int ||
        nomComplet is! String ||
        moyenne is! num ||
        rang is! int) {
      throw const ApiFormatException(
        'Les données du classement ne correspondent pas au format attendu.',
      );
    }

    return ClassementEntry(
      idStudent: idStudent,
      nomComplet: nomComplet,
      moyenne: moyenne.toDouble(),
      rang: rang,
    );
  }
}
