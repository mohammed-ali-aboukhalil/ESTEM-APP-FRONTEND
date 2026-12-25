class FiliereRequest {
  const FiliereRequest({required this.codeFiliere, required this.nomFiliere});

  final String codeFiliere;
  final String nomFiliere;

  Map<String, dynamic> toJson() => {
    'codeFiliere': codeFiliere,
    'nomFiliere': nomFiliere,
  };
}
