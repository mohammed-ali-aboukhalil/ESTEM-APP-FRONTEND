import '../../../core/network/api_exceptions.dart';

class StudentRanking {
  const StudentRanking({
    required this.idStudent,
    required this.moyenne,
    required this.rang,
  });

  final int idStudent;
  final double moyenne;
  final int rang;

  factory StudentRanking.fromJson(Map<String, dynamic> json) {
    final idStudent = json['idStudent'];
    final moyenne = json['moyenne'];
    final rang = json['rang'];
    if (idStudent is! int || moyenne is! num || rang is! int) {
      throw const ApiFormatException(
        'Les données du classement ne correspondent pas au format attendu.',
      );
    }

    return StudentRanking(
      idStudent: idStudent,
      moyenne: moyenne.toDouble(),
      rang: rang,
    );
  }
}
