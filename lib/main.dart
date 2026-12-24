import 'package:flutter/material.dart';

import 'app/routes.dart';
import 'app/theme/app_theme.dart';

void main() {
  runApp(const EstemAdminApp());
}

class EstemAdminApp extends StatefulWidget {
  const EstemAdminApp({super.key});

  @override
  State<EstemAdminApp> createState() => _EstemAdminAppState();
}

class _EstemAdminAppState extends State<EstemAdminApp> {
  late final _router = createAppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ESTEM Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }
}
