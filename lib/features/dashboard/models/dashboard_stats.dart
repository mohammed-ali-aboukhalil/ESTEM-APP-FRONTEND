import '../../../core/network/api_exceptions.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalEtudiants,
    required this.nombreAdmis,
    required this.tauxReussitePourcent,
    required this.moyenneGenerale,
  });

  final int totalEtudiants;
  final int nombreAdmis;
  final double tauxReussitePourcent;
  final double moyenneGenerale;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final totalEtudiants = json['totalEtudiants'];
    final nombreAdmis = json['nombreAdmis'];
    final tauxReussitePourcent = json['tauxReussitePourcent'];
    final moyenneGenerale = json['moyenneGenerale'];

    if (totalEtudiants is! int ||
        nombreAdmis is! int ||
        tauxReussitePourcent is! num ||
        moyenneGenerale is! num) {
      throw const ApiFormatException(
        'Les statistiques reçues ne correspondent pas au format attendu.',
      );
    }

    return DashboardStats(
      totalEtudiants: totalEtudiants,
      nombreAdmis: nombreAdmis,
      tauxReussitePourcent: tauxReussitePourcent.toDouble(),
      moyenneGenerale: moyenneGenerale.toDouble(),
    );
  }
}

class DashboardData {
  const DashboardData({
    required this.stats,
    required this.filieresCount,
    required this.professeursCount,
    required this.modulesCount,
    required this.supplementaryErrors,
  });

  final DashboardStats? stats;
  final int? filieresCount;
  final int? professeursCount;
  final int? modulesCount;
  final List<String> supplementaryErrors;
}
