import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/dashboard_repository.dart';
import '../models/dashboard_stats.dart';

class DashboardController extends ChangeNotifier {
  DashboardController({required this.repository});

  final DashboardRepository repository;

  DashboardData? _data;
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  DashboardData? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  Future<void> load({bool force = false}) {
    final activeOperation = _loadOperation;
    if (activeOperation != null) return activeOperation;
    if (_hasLoaded && !force) return Future<void>.value();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final operation = _load();
    _loadOperation = operation;
    return operation.whenComplete(() {
      if (identical(_loadOperation, operation)) {
        _loadOperation = null;
      }
    });
  }

  Future<void> refresh() => load(force: true);

  Future<void> _load() async {
    try {
      _data = await repository.fetchDashboard();
      _errorMessage = null;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _hasLoaded = true;
      _isLoading = false;
      notifyListeners();
    }
  }
}
