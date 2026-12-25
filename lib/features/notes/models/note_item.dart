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
    final idNote = json['idNote'];
    final valeur = json['valeur'];
    final dateExamen = json['dateExamen'];
    final idStudent = json['idStudent'];
    final nomCompletStudent = json['nomCompletStudent'];
    final idModule = json['idModule'];
    final nomModule = json['nomModule'];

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
