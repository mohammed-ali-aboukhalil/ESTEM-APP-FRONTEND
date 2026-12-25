import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../students/models/filiere.dart';
import '../models/classement_entry.dart';
import 'filiere_controller.dart';

Future<void> showFiliereDetailsSheet(
  BuildContext context, {
  required Filiere filiere,
  required FiliereController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        FiliereDetailsSheet(filiere: filiere, controller: controller),
  );
}

class FiliereDetailsSheet extends StatefulWidget {
  const FiliereDetailsSheet({
    required this.filiere,
    required this.controller,
    super.key,
  });

  final Filiere filiere;
  final FiliereController controller;

  @override
  State<FiliereDetailsSheet> createState() => _FiliereDetailsSheetState();
}

class _FiliereDetailsSheetState extends State<FiliereDetailsSheet> {
  static final _averageFormat = NumberFormat('0.##', 'fr_FR');
  late Future<List<ClassementEntry>> _rankingFuture;

  @override
  void initState() {
    super.initState();
    _rankingFuture = widget.controller.getClassement(widget.filiere.idFiliere);
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            widget.filiere.nomFiliere,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _FiliereDetailRow(
                    label: 'Identifiant',
                    value: '${widget.filiere.idFiliere}',
                  ),
                  _FiliereDetailRow(
                    label: 'Code',
                    value: widget.filiere.codeFiliere,
                  ),
                  _FiliereDetailRow(
                    label: 'Nom',
                    value: widget.filiere.nomFiliere,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Classement des étudiants',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<ClassementEntry>>(
            future: _rankingFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return _RankingError(
                  error: snapshot.error,
                  onRetry: () => setState(
                    () => _rankingFuture = widget.controller.getClassement(
                      widget.filiere.idFiliere,
                    ),
                  ),
                );
              }

              final ranking = snapshot.requireData;
              if (ranking.isEmpty) {
                return const SizedBox(
                  height: 150,
                  child: EmptyState(
                    message: 'Aucun étudiant classé dans cette filière.',
                    icon: Icons.leaderboard_outlined,
                  ),
                );
              }
              return Column(
                children: [
                  for (final entry in ranking)
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text('${entry.rang}')),
                        title: Text(
                          entry.nomComplet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('Étudiant #${entry.idStudent}'),
                        trailing: Text(
                          '${_averageFormat.format(entry.moyenne)} / 20',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RankingError extends StatelessWidget {
  const _RankingError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException
        ? (error as ApiException).message
        : 'Impossible de charger le classement.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FiliereDetailRow extends StatelessWidget {
  const _FiliereDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
