import 'package:flutter/foundation.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/admin_repository.dart';
import '../models/admin_account.dart';
import '../models/admin_requests.dart';

class AdminController extends ChangeNotifier {
  AdminController({required this.repository});

  final AdminRepository repository;

  List<AdminAccount> _admins = const [];
  String _searchQuery = '';
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;
  Future<void>? _loadOperation;

  List<AdminAccount> get admins => List.unmodifiable(_admins);
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  List<AdminAccount> get filteredAdmins {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return List.unmodifiable(_admins);
    return _admins
        .where(
          (admin) =>
              admin.fullName.toLowerCase().contains(query) ||
              admin.username.toLowerCase().contains(query) ||
              admin.email.toLowerCase().contains(query) ||
              admin.idAdmin.toString().contains(query) ||
              (admin.role?.toLowerCase().contains(query) ?? false),
        )
        .toList(growable: false);
  }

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
      if (identical(_loadOperation, operation)) _loadOperation = null;
    });
  }

  Future<void> refresh() => load(force: true);

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  Future<AdminAccount> createAdmin(AdminCreateRequest request) async {
    final admin = await repository.createAdmin(request);
    _admins = [..._admins, admin];
    notifyListeners();
    return admin;
  }

  Future<AdminAccount> updateAdmin(
    int idAdmin,
    AdminUpdateRequest request,
  ) async {
    final admin = await repository.updateAdmin(idAdmin, request);
    _admins = [
      for (final existing in _admins)
        if (existing.idAdmin == idAdmin) admin else existing,
    ];
    notifyListeners();
    return admin;
  }

  Future<void> deleteAdmin(int idAdmin) async {
    await repository.deleteAdmin(idAdmin);
    _admins = _admins
        .where((admin) => admin.idAdmin != idAdmin)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      _admins = await repository.getAdmins();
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
