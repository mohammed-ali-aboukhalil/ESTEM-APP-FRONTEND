import '../../../core/network/api_exceptions.dart';
import '../../students/models/filiere.dart';

class ProfessorStudent {
  const ProfessorStudent({
    required this.idStudent,
    required this.firstNameStudent,
    required this.lastNameStudent,
    required this.filiere,
  });

  final int idStudent;
  final String firstNameStudent;
  final String lastNameStudent;
  final Filiere filiere;

  String get fullName => '$firstNameStudent $lastNameStudent'.trim();

  factory ProfessorStudent.fromJson(Map<String, dynamic> json) {
    final id = json['idStudent'];
    final firstName = json['firstNameStudent'];
    final lastName = json['lastNameStudent'];
    final filiereJson = json['filiere'];
    if (id is! num ||
        firstName is! String ||
        lastName is! String ||
        filiereJson is! Map<String, dynamic>) {
      throw const ApiFormatException(
        'Les données de l’étudiant ne correspondent pas au format attendu.',
      );
    }

    return ProfessorStudent(
      idStudent: id.toInt(),
      firstNameStudent: firstName,
      lastNameStudent: lastName,
      filiere: Filiere.fromJson(filiereJson),
    );
  }
}
