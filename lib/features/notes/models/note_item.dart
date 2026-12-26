import '../../../core/network/api_exceptions.dart';

class NoteItem {
  const NoteItem({
    required this.idNote,
    required this.valeur,
    required this.dateExamen,
    required this.idStudent,
    required this.nomCompletStudent,
    required this.idModule,
    required this.nomModule,
  });

  final int idNote;
  final double valeur;
  final DateTime dateExamen;
  final int idStudent;
  final String nomCompletStudent;
  final int idModule;
  final String nomModule;

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    final idNote = json['idNote'] ?? json['id'];
    final valeur = json['valeur'] ?? json['note'];
    final dateExamen = json['dateExamen'] ?? json['date'];

    final studentObj = json['student'] ?? json['etudiant'];
    final idStudent =
        json['idStudent'] ??
        (studentObj is Map ? studentObj['idStudent'] : null);
    final nomCompletStudent =
        json['nomCompletStudent'] ??
        (studentObj is Map
            ? (studentObj['firstNameStudent'] != null
                ? '${studentObj['firstNameStudent']} ${studentObj['lastNameStudent']}'
                    .trim()
                : '${studentObj['prenom'] ?? ''} ${studentObj['nom'] ?? ''}'
                    .trim())
            : null);

    final moduleObj = json['module'];
    final idModule =
        json['idModule'] ?? (moduleObj is Map ? moduleObj['idModule'] : null);
    final nomModule =
        json['nomModule'] ??
        (moduleObj is Map ? moduleObj['nomModule'] : null);

    if (idNote is! int ||
        valeur is! num ||
        dateExamen is! String ||
        idStudent is! int ||
        nomCompletStudent is! String ||
        idModule is! int ||
        nomModule is! String) {
      throw const ApiFormatException(
        'Les données de la note ne correspondent pas au format attendu.',
      );
    }

    final parsedDate = DateTime.tryParse(dateExamen);
    if (parsedDate == null) {
      throw const ApiFormatException(
        'La date de la note reçue ne correspond pas au format attendu.',
      );
    }

    return NoteItem(
      idNote: idNote,
      valeur: valeur.toDouble(),
      dateExamen: parsedDate,
      idStudent: idStudent,
      nomCompletStudent: nomCompletStudent,
      idModule: idModule,
      nomModule: nomModule,
    );
  }
}
