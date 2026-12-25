import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/presentation/auth_controller.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().userSession;
    if (user == null || user.role != 'STUDENT') {
      return const Center(child: Text('Le profil étudiant est indisponible.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: const Icon(Icons.person_outline, size: 34),
                ),
                const SizedBox(height: 12),
                Text(
                  user.nomComplet,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Text('Étudiant'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ProfileField(label: 'Identifiant étudiant', value: '${user.idUser}'),
        _ProfileField(label: 'Prénom', value: user.prenom),
        _ProfileField(label: 'Nom', value: user.nom),
        _ProfileField(label: 'Nom d’utilisateur', value: user.username),
        _ProfileField(label: 'Email', value: user.email),
        _ProfileField(
          label: 'Filière',
          value: user.filiere?.nomFiliere ?? 'Non renseignée',
        ),
        if (user.filiere != null)
          _ProfileField(
            label: 'Code filière',
            value: user.filiere!.codeFiliere,
          ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}
