import '../../../core/network/api_exceptions.dart';
import 'filiere.dart';

class Student {
  const Student({
    required this.idStudent,
    required this.username,
    required this.firstNameStudent,
    required this.lastNameStudent,
    required this.emailStudent,
    required this.filiere,
  });

  final int idStudent;
  final String username;
  final String firstNameStudent;
  final String lastNameStudent;
  final String emailStudent;
  final Filiere? filiere;

  String get fullName => '$firstNameStudent $lastNameStudent'.trim();

  factory Student.fromJson(Map<String, dynamic> json) {
    final id = json['idStudent'];
    final username = json['username'];
    final firstName = json['firstNameStudent'];
    final lastName = json['lastNameStudent'];
    final email = json['emailStudent'];
    final filiereJson = json['filiere'];
    if (id is! int ||
        username is! String ||
        firstName is! String ||
        lastName is! String ||
        email is! String ||
        (filiereJson != null && filiereJson is! Map<String, dynamic>)) {
      throw const ApiFormatException(
        'Les données de l’étudiant reçues ne correspondent pas au format attendu.',
      );
    }

    return Student(
      idStudent: id,
      username: username,
      firstNameStudent: firstName,
      lastNameStudent: lastName,
      emailStudent: email,
      filiere: filiereJson == null
          ? null
          : Filiere.fromJson(filiereJson as Map<String, dynamic>),
    );
  }
}
