class StudentCreateRequest {
  const StudentCreateRequest({
    required this.username,
    required this.password,
    required this.firstNameStudent,
    required this.lastNameStudent,
    required this.emailStudent,
    required this.idFiliere,
  });

  final String username;
  final String password;
  final String firstNameStudent;
  final String lastNameStudent;
  final String emailStudent;
  final int idFiliere;

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'firstNameStudent': firstNameStudent,
    'lastNameStudent': lastNameStudent,
    'emailStudent': emailStudent,
    'filiere': {'idFiliere': idFiliere},
  };
}

class StudentUpdateRequest {
  const StudentUpdateRequest({
    required this.firstNameStudent,
    required this.lastNameStudent,
    required this.emailStudent,
    required this.idFiliere,
  });

  final String firstNameStudent;
  final String lastNameStudent;
  final String emailStudent;
  final int idFiliere;

  Map<String, dynamic> toJson() => {
    'firstNameStudent': firstNameStudent,
    'lastNameStudent': lastNameStudent,
    'emailStudent': emailStudent,
    'filiere': {'idFiliere': idFiliere},
  };
}
