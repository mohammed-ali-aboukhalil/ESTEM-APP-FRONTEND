import 'package:flutter/material.dart';

import '../services/api_service.dart';

class FilieresScreen extends StatefulWidget {
  const FilieresScreen({super.key});

  @override
  State<FilieresScreen> createState() => _FilieresScreenState();
}

class _FilieresScreenState extends State<FilieresScreen> {
  List<dynamic> filieres = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    filieres = await ApiService.getList("/filieres");
    setState(() => loading = false);
  }

  Future<void> _showClassement(int idFiliere, String nomFiliere) async {
    final classement = await ApiService.getList(
      "/filieres/$idFiliere/classement",
    );
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Classement - $nomFiliere"),
        content: classement.isEmpty
            ? const Text("Aucun étudiant dans cette filière.")
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: classement
                    .map(
                      (c) => ListTile(
                        leading: CircleAvatar(child: Text("#${c['rang']}")),
                        title: Text("${c['nomComplet']}"),
                        trailing: Text(
                          "${c['moyenne']}/20",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                    .toList(),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Fermer"),
          ),
        ],
      ),
    );
  }

  void _openForm({Map<String, dynamic>? filiere}) {
    final codeCtrl = TextEditingController(text: filiere?["codeFiliere"] ?? "");
    final nomCtrl = TextEditingController(text: filiere?["nomFiliere"] ?? "");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(filiere == null ? "Ajouter une filière" : "Modifier"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: "Code (ex: SDDI)"),
            ),
            TextField(
              controller: nomCtrl,
              decoration: const InputDecoration(labelText: "Nom complet"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              final body = {
                "codeFiliere": codeCtrl.text,
                "nomFiliere": nomCtrl.text,
              };
              if (filiere == null) {
                await ApiService.postItem("/filieres", body);
              } else {
                await ApiService.putItem(
                  "/filieres/${filiere['idFiliere']}",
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestion des Filières")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: filieres.length,
              itemBuilder: (_, i) {
                final f = filieres[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    title: Text("${f['codeFiliere']} - ${f['nomFiliere']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.leaderboard,
                            color: Colors.amber,
                          ),
                          tooltip: "Classement",
                          onPressed: () =>
                              _showClassement(f["idFiliere"], f["codeFiliere"]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _openForm(filiere: f),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ApiService.deleteItem(
                              "/filieres/${f['idFiliere']}",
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
