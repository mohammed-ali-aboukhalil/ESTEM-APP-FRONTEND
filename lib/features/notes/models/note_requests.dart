class NoteCreateRequest {
  const NoteCreateRequest({
    required this.valeur,
    required this.dateExamen,
    required this.idStudent,
    required this.idModule,
  });

  final double valeur;
  final String dateExamen;
  final int idStudent;
  final int idModule;

  Map<String, dynamic> toJson() => {
    'valeur': valeur,
    'dateExamen': dateExamen,
    'idStudent': idStudent,
    'idModule': idModule,
  };
}

class NoteUpdateRequest {
  const NoteUpdateRequest({
    required this.valeur,
    required this.dateExamen,
    required this.idStudent,
    required this.idModule,
  });

  final double valeur;
  final String dateExamen;
  final int idStudent;
  final int idModule;

  Map<String, dynamic> toJson() => {
    'valeur': valeur,
    'dateExamen': dateExamen,
    'idStudent': idStudent,
    'idModule': idModule,
  };
}
