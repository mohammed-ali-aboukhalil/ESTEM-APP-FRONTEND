import 'package:flutter/material.dart';

import '../services/api_service.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<dynamic> notes = [];
  List<dynamic> students = [];
  List<dynamic> modules = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    notes = await ApiService.getList("/notes");
    students = await ApiService.getList("/students");
    modules = await ApiService.getList("/modules");
    setState(() => loading = false);
  }

  void _openForm({Map<String, dynamic>? note}) {
    final valCtrl = TextEditingController(
      text: note != null ? "${note['valeur']}" : "15.0",
    );
    final dateCtrl = TextEditingController(
      text: note?["dateExamen"] ?? "2026-12-03",
    );
    int? idStd =
        note?["student"]?["idStudent"] ??
        (students.isNotEmpty ? students.first["idStudent"] : null);
    int? idMod =
        note?["module"]?["idModule"] ??
        (modules.isNotEmpty ? modules.first["idModule"] : null);

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(note == null ? "Ajouter une note" : "Modifier la note"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: idStd,
                  decoration: const InputDecoration(labelText: "Étudiant"),
                  items: students
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s["idStudent"],
                          child: Text(
                            "${s['firstNameStudent']} ${s['lastNameStudent']}",
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => idStd = v),
                ),
                DropdownButtonFormField<int>(
                  value: idMod,
                  decoration: const InputDecoration(labelText: "Module"),
                  items: modules
                      .map(
                        (m) => DropdownMenuItem<int>(
                          value: m["idModule"],
                          child: Text("${m['nomModule']}"),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => idMod = v),
                ),
                TextField(
                  controller: valCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Note (/20)"),
                ),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: "Date (AAAA-MM-JJ)",
                  ),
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
                  "valeur": double.tryParse(valCtrl.text) ?? 0.0,
                  "dateExamen": dateCtrl.text,
                  "student": idStd != null ? {"idStudent": idStd} : null,
                  "module": idMod != null ? {"idModule": idMod} : null,
                };
                if (note == null) {
                  await ApiService.postItem("/notes", body);
                } else {
                  await ApiService.putItem("/notes/${note['idNote']}", body);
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
      appBar: AppBar(title: const Text("Gestion des Notes")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (_, i) {
                final n = notes[i];
                final stdName =
                    "${n['student']?['firstNameStudent'] ?? ''} ${n['student']?['lastNameStudent'] ?? ''}";
                final modName = n['module']?['nomModule'] ?? '';
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    title: Text("$stdName • $modName"),
                    subtitle: Text(
                      "Note : ${n['valeur']}/20  |  Date : ${n['dateExamen']}",
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _openForm(note: n),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ApiService.deleteItem(
                              "/notes/${n['idNote']}",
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
