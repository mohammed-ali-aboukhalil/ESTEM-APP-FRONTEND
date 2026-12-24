import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/routes.dart';
import '../app/theme/app_colors.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  final String adminName;
  const DashboardScreen({super.key, required this.adminName});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final data = await ApiService.getObject("/students/stats");
      if (mounted) setState(() => stats = data);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Admin : ${widget.adminName}"),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStats),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Déconnexion",
            onPressed: () {
              ApiService.logout();
              context.go(AppRoutes.login);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: stats == null
                  ? const Center(child: CircularProgressIndicator())
                  : GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.2,
                      children: [
                        _statItem("Étudiants", "${stats!['totalEtudiants']}"),
                        _statItem("Admis", "${stats!['nombreAdmis']}"),
                        _statItem(
                          "Réussite",
                          "${stats!['tauxReussitePourcent']}%",
                        ),
                        _statItem("Moy. Gén.", "${stats!['moyenneGenerale']}"),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Gestion CRUD des Tables",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _menuTile(
            context,
            "Étudiants & Moyennes",
            Icons.school,
            AppColors.indigo,
            AppRoutes.students,
          ),
          _menuTile(
            context,
            "Filières & Classements",
            Icons.account_tree,
            AppColors.navy,
            AppRoutes.filieres,
          ),
          _menuTile(
            context,
            "Professeurs",
            Icons.person_outline,
            AppColors.indigo,
            AppRoutes.professors,
          ),
          _menuTile(
            context,
            "Modules & Coefficients",
            Icons.book,
            AppColors.warning,
            AppRoutes.modules,
          ),
          _menuTile(
            context,
            "Notes d'Examens",
            Icons.grade,
            AppColors.success,
            AppRoutes.notes,
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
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
        onTap: () async {
          await context.push(route);
          if (mounted) _loadStats();
        },
      ),
    );
  }
}
