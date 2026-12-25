class ModuleCreateRequest {
  const ModuleCreateRequest({
    required this.nomModule,
    required this.coefficient,
    required this.idFiliere,
    required this.idProfesseur,
  });

  final String nomModule;
  final double coefficient;
  final int idFiliere;
  final int idProfesseur;

  Map<String, dynamic> toJson() => {
    'nomModule': nomModule,
    'coefficient': coefficient,
    'idFiliere': idFiliere,
    'idProfesseur': idProfesseur,
  };
}

class ModuleUpdateRequest {
  const ModuleUpdateRequest({
    required this.nomModule,
    required this.coefficient,
    required this.idFiliere,
    required this.idProfesseur,
  });

  final String nomModule;
  final double coefficient;
  final int idFiliere;
  final int idProfesseur;

  Map<String, dynamic> toJson() => {
    'nomModule': nomModule,
    'coefficient': coefficient,
    'idFiliere': idFiliere,
    'idProfesseur': idProfesseur,
  };
}
