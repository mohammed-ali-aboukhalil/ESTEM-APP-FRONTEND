import 'package:flutter/material.dart';

import '../services/api_service.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List<dynamic> students = [];
  List<dynamic> filieres = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    students = await ApiService.getList("/students");
    filieres = await ApiService.getList("/filieres");
    setState(() => loading = false);
  }

  Future<void> _showMoyenne(int idStudent) async {
    final data = await ApiService.getObject("/students/$idStudent/moyenne");
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(data["nomComplet"] ?? "Moyenne"),
        content: Text(
          "Moyenne pondérée : ${data['moyenne']} / 20\nStatut : ${data['statut']}",
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _openForm({Map<String, dynamic>? student}) {
    final fnCtrl = TextEditingController(
      text: student?["firstNameStudent"] ?? "",
    );
    final lnCtrl = TextEditingController(
      text: student?["lastNameStudent"] ?? "",
    );
    final emailCtrl = TextEditingController(
      text: student?["emailStudent"] ?? "",
    );
    int? selectedFiliereId =
        student?["filiere"]?["idFiliere"] ??
        (filieres.isNotEmpty ? filieres.first["idFiliere"] : null);

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            student == null ? "Ajouter un étudiant" : "Modifier l'étudiant",
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fnCtrl,
                  decoration: const InputDecoration(labelText: "Prénom"),
                ),
                TextField(
                  controller: lnCtrl,
                  decoration: const InputDecoration(labelText: "Nom"),
                ),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: "Email"),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedFiliereId,
                  decoration: const InputDecoration(labelText: "Filière"),
                  items: filieres
                      .map(
                        (f) => DropdownMenuItem<int>(
                          value: f["idFiliere"],
                          child: Text(
                            "${f['codeFiliere']} - ${f['nomFiliere']}",
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) =>
                      setDialogState(() => selectedFiliereId = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () async {
                final body = {
                  "firstNameStudent": fnCtrl.text,
                  "lastNameStudent": lnCtrl.text,
                  "emailStudent": emailCtrl.text,
                  "filiere": selectedFiliereId != null
                      ? {"idFiliere": selectedFiliereId}
                      : null,
                };
                if (student == null) {
                  await ApiService.postItem("/students", body);
                } else {
                  await ApiService.putItem(
                    "/students/${student['idStudent']}",
                    body,
                  );
                }
                if (!mounted) return;
                Navigator.pop(ctx);
                _loadData();
              },
              child: const Text("Enregistrer"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestion des Étudiants")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: students.length,
              itemBuilder: (_, i) {
                final s = students[i];
                final codeFiliere = s["filiere"]?["codeFiliere"] ?? "Aucune";
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    title: Text(
                      "${s['firstNameStudent']} ${s['lastNameStudent']}",
                    ),
                    subtitle: Text(
                      "${s['emailStudent']} • Filière : $codeFiliere",
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.calculate,
                            color: Colors.green,
                          ),
                          tooltip: "Voir moyenne",
                          onPressed: () => _showMoyenne(s["idStudent"]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _openForm(student: s),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ApiService.deleteItem(
                              "/students/${s['idStudent']}",
                            );
                            _loadData();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
