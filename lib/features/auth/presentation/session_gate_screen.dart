import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/api_error_view.dart';
import 'auth_controller.dart';

class SessionGateScreen extends StatelessWidget {
  const SessionGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AuthController>();
    if (controller.status == AuthStatus.restoreUnavailable) {
      return Scaffold(
        body: ApiErrorView(
          message:
              controller.errorMessage ?? 'Impossible de vérifier la session.',
          onRetry: controller.retryRestore,
        ),
      );
    }

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
