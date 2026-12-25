import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme/app_colors.dart';
import '../core/widgets/api_error_view.dart';
import '../core/widgets/empty_state.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/dashboard/models/dashboard_stats.dart';
import '../features/dashboard/presentation/dashboard_controller.dart';

class DashboardScreen extends StatefulWidget {
  final String adminName;
  const DashboardScreen({super.key, required this.adminName});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static final _integerFormat = NumberFormat.decimalPattern('fr_FR');
  static final _decimalFormat = NumberFormat('0.##', 'fr_FR');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<DashboardController>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardController>(
      builder: (context, controller, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Tableau de bord'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Actualiser les statistiques',
              onPressed: controller.isLoading
                  ? null
                  : () => unawaited(controller.refresh()),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Déconnexion',
              onPressed: _logout,
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _welcomeCard(),
              const SizedBox(height: 24),
              _sectionTitle('Indicateurs clés'),
              const SizedBox(height: 12),
              if (controller.isLoading && controller.data == null)
                const SizedBox(
                  height: 190,
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Chargement des statistiques',
                    ),
                  ),
                )
              else if (controller.errorMessage != null &&
                  controller.data == null)
                SizedBox(
                  height: 220,
                  child: ApiErrorView(
                    message: controller.errorMessage!,
                    onRetry: () => unawaited(controller.refresh()),
                  ),
                )
              else if (controller.data?.stats == null)
                const SizedBox(
                  height: 170,
                  child: EmptyState(
                    message:
                        'Aucune statistique n’est disponible pour le moment.',
                    icon: Icons.insights_outlined,
                  ),
                )
              else
                _statsGrid(controller.data!.stats!),
              if (controller.isLoading && controller.data != null)
                const LinearProgressIndicator(),
              if (controller.errorMessage != null &&
                  controller.data != null) ...[
                const SizedBox(height: 12),
                _messageBanner(
                  message: controller.errorMessage!,
                  icon: Icons.cloud_off_outlined,
                  color: AppColors.error,
                  onRetry: () => unawaited(controller.refresh()),
                ),
              ],
              if (controller.data case final data?
                  when data.supplementaryErrors.isNotEmpty) ...[
                const SizedBox(height: 12),
                _messageBanner(
                  message:
                      'Certaines données complémentaires sont indisponibles :\n'
                      '${data.supplementaryErrors.join('\n')}',
                  icon: Icons.info_outline,
                  color: AppColors.warning,
                  onRetry: () => unawaited(controller.refresh()),
                ),
              ],
              if (_hasCounts(controller.data)) ...[
                const SizedBox(height: 24),
                _sectionTitle('Ressources de l’établissement'),
                const SizedBox(height: 12),
                _countsGrid(controller.data!),
              ],
              const SizedBox(height: 24),
              _sectionTitle('Accès rapides'),
              const SizedBox(height: 10),
              _menuTile(
                context,
                'Étudiants & moyennes',
                Icons.school_outlined,
                AppColors.indigo,
                AppRoutes.students,
              ),
              _menuTile(
                context,
                'Filières & classements',
                Icons.account_tree_outlined,
                AppColors.navy,
                AppRoutes.filieres,
              ),
              _menuTile(
                context,
                'Professeurs',
                Icons.person_outline,
                AppColors.indigo,
                AppRoutes.professors,
              ),
              _menuTile(
                context,
                'Modules & coefficients',
                Icons.menu_book_outlined,
                AppColors.warning,
                AppRoutes.modules,
              ),
              _menuTile(
                context,
                'Notes d’examens',
                Icons.grade_outlined,
                AppColors.success,
                AppRoutes.notes,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomeCard() {
    final name = widget.adminName.trim().isEmpty
        ? 'Administrateur'
        : widget.adminName;
    return Card(
      color: AppColors.navy,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.white24,
              foregroundColor: Colors.white,
              child: Icon(Icons.waving_hand_outlined),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bienvenue, $name',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vue d’ensemble de votre établissement',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  Widget _statsGrid(DashboardStats stats) {
    final items = [
      (
        'Étudiants',
        _integerFormat.format(stats.totalEtudiants),
        Icons.school_outlined,
        AppColors.navy,
      ),
      (
        'Admis',
        _integerFormat.format(stats.nombreAdmis),
        Icons.verified_outlined,
        AppColors.success,
      ),
      (
        'Taux de réussite',
        '${_decimalFormat.format(stats.tauxReussitePourcent)}%',
        Icons.trending_up,
        AppColors.indigo,
      ),
      (
        'Moyenne générale',
        _decimalFormat.format(stats.moyenneGenerale),
        Icons.bar_chart,
        AppColors.warning,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.18,
      children: [
        for (final item in items)
          _StatCard(
            label: item.$1,
            value: item.$2,
            icon: item.$3,
            color: item.$4,
          ),
      ],
    );
  }

  bool _hasCounts(DashboardData? data) =>
      data != null &&
      (data.filieresCount != null ||
          data.professeursCount != null ||
          data.modulesCount != null);

  Widget _countsGrid(DashboardData data) {
    final items = [
      ('Filières', data.filieresCount, Icons.account_tree_outlined),
      ('Professeurs', data.professeursCount, Icons.person_outline),
      ('Modules', data.modulesCount, Icons.menu_book_outlined),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 0.95,
      children: [
        for (final item in items)
          if (item.$2 != null)
            _CountCard(
              label: item.$1,
              value: _integerFormat.format(item.$2),
              icon: item.$3,
            )
          else
            const SizedBox.shrink(),
      ],
    );
  }

  Widget _messageBanner({
    required String message,
    required IconData icon,
    required Color color,
    required VoidCallback onRetry,
  }) {
    return Card(
      color: color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    String route,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => context.push(route),
      ),
    );
  }

  Future<void> _logout() async {
    await context.read<AuthController>().logout();
    if (mounted) context.go(AppRoutes.login);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const Spacer(),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.indigo, size: 21),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
