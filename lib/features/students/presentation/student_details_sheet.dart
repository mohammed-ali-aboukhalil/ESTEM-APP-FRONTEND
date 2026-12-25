import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exceptions.dart';
import '../models/student.dart';
import '../models/student_average.dart';
import 'student_controller.dart';

Future<void> showStudentDetailsSheet(
  BuildContext context, {
  required int idStudent,
  required StudentController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        StudentDetailsSheet(idStudent: idStudent, controller: controller),
  );
}

class StudentDetailsSheet extends StatefulWidget {
  const StudentDetailsSheet({
    required this.idStudent,
    required this.controller,
    super.key,
  });

  final int idStudent;
  final StudentController controller;

  @override
  State<StudentDetailsSheet> createState() => _StudentDetailsSheetState();
}

class _StudentDetailsSheetState extends State<StudentDetailsSheet> {
  static final _averageFormat = NumberFormat('0.##', 'fr_FR');
  late Future<Student> _studentFuture;
  late Future<StudentAverage> _averageFuture;

  @override
  void initState() {
    super.initState();
    _studentFuture = widget.controller.getStudentDetails(widget.idStudent);
    _averageFuture = widget.controller.getStudentAverage(widget.idStudent);
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.86,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            'Profil étudiant',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          FutureBuilder<Student>(
            future: _studentFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _DetailError(
                  error: snapshot.error,
                  onRetry: () => setState(
                    () => _studentFuture = widget.controller.getStudentDetails(
                      widget.idStudent,
                    ),
                  ),
                );
              }
              return _profile(snapshot.requireData);
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Moyenne et statut',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FutureBuilder<StudentAverage>(
            future: _averageFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return _DetailError(
                  error: snapshot.error,
                  onRetry: () => setState(
                    () => _averageFuture = widget.controller.getStudentAverage(
                      widget.idStudent,
                    ),
                  ),
                );
              }
              return _average(snapshot.requireData);
            },
          ),
        ],
      ),
    );
  }

  Widget _profile(Student student) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _DetailRow(label: 'Identifiant', value: '${student.idStudent}'),
            _DetailRow(label: 'Prénom et nom', value: student.fullName),
            _DetailRow(label: 'Nom d’utilisateur', value: student.username),
            _DetailRow(label: 'Email', value: student.emailStudent),
            _DetailRow(
              label: 'Filière',
              value: student.filiere == null
                  ? 'Non renseignée'
                  : '${student.filiere!.codeFiliere} — ${student.filiere!.nomFiliere}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _average(StudentAverage average) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.assessment_outlined, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_averageFormat.format(average.moyenne)} / 20'),
                  const SizedBox(height: 4),
                  Text('Statut : ${average.statut}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException
        ? (error as ApiException).message
        : 'Impossible de charger cette information.';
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
