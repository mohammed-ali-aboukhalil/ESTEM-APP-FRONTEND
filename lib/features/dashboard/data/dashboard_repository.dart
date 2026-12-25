import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../models/dashboard_stats.dart';

class DashboardRepository {
  const DashboardRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<DashboardData> fetchDashboard() async {
    final results = await Future.wait<Object?>([
      apiClient.get('/students/stats'),
      _fetchCount('/filieres'),
      _fetchCount('/professeurs'),
      _fetchCount('/modules'),
    ]);

    final statsResponse = results[0];
    final stats = switch (statsResponse) {
      null => null,
      Map<String, dynamic> response => DashboardStats.fromJson(response),
      _ => throw const ApiFormatException(
        'Format de réponse invalide pour les statistiques.',
      ),
    };
    final filieres = results[1] as _CountResult;
    final professeurs = results[2] as _CountResult;
    final modules = results[3] as _CountResult;

    return DashboardData(
      stats: stats,
      filieresCount: filieres.count,
      professeursCount: professeurs.count,
      modulesCount: modules.count,
      supplementaryErrors: [
        if (filieres.error != null) 'Filières : ${filieres.error}',
        if (professeurs.error != null) 'Professeurs : ${professeurs.error}',
        if (modules.error != null) 'Modules : ${modules.error}',
      ],
    );
  }

  Future<_CountResult> _fetchCount(String endpoint) async {
    try {
      final response = await apiClient.get(endpoint);
      if (response is! List) {
        throw ApiFormatException(
          'Format de réponse invalide pour $endpoint : une liste JSON était attendue.',
        );
      }
      return _CountResult(count: response.length);
    } on ApiException catch (error) {
      return _CountResult(error: error.message);
    }
  }
}

class _CountResult {
  const _CountResult({this.count, this.error});

  final int? count;
  final String? error;
}
