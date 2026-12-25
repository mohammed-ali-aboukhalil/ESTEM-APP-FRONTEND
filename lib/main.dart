import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/routes.dart';
import 'app/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'services/api_service.dart';

void main() {
  runApp(const EstemAdminApp());
}

class EstemAdminApp extends StatefulWidget {
  const EstemAdminApp({this.authController, super.key});

  final AuthController? authController;

  @override
  State<EstemAdminApp> createState() => _EstemAdminAppState();
}

class _EstemAdminAppState extends State<EstemAdminApp> {
  late final AuthController _authController =
      widget.authController ??
      AuthController(
        repository: AuthRepository(
          apiClient: ApiService.apiClient,
          tokenStore: ApiService.tokenStorage,
        ),
      );
  late final _router = createAppRouter(_authController);

  @override
  void initState() {
    super.initState();
    ApiService.apiClient.setUnauthorizedHandler(
      _authController.handleUnauthorized,
    );
    unawaited(_authController.initialize());
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthController>.value(
      value: _authController,
      child: MaterialApp.router(
        title: 'ESTEM Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }

  @override
  void dispose() {
    _router.dispose();
    ApiService.apiClient.setUnauthorizedHandler(null);
    _authController.dispose();
    super.dispose();
  }
}
