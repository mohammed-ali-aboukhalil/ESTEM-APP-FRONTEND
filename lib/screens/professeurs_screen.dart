import 'package:flutter/material.dart';

import '../services/api_service.dart';

class ProfesseursScreen extends StatefulWidget {
  const ProfesseursScreen({super.key});

  @override
  State<ProfesseursScreen> createState() => _ProfesseursScreenState();
}

class _ProfesseursScreenState extends State<ProfesseursScreen> {
  List<dynamic> profs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    profs = await ApiService.getList("/professeurs");
    setState(() => loading = false);
  }

  void _openForm({Map<String, dynamic>? prof}) {
    final nomCtrl = TextEditingController(text: prof?["nomProfesseur"] ?? "");
    final specCtrl = TextEditingController(text: prof?["specialite"] ?? "");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(prof == null ? "Ajouter un professeur" : "Modifier"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomCtrl,
              decoration: const InputDecoration(labelText: "Nom du professeur"),
            ),
            TextField(
              controller: specCtrl,
              decoration: const InputDecoration(labelText: "Spécialité"),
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
                "nomProfesseur": nomCtrl.text,
                "specialite": specCtrl.text,
              };
              if (prof == null) {
                await ApiService.postItem("/professeurs", body);
              } else {
                await ApiService.putItem(
                  "/professeurs/${prof['idProfesseur']}",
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
      appBar: AppBar(title: const Text("Gestion des Professeurs")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: profs.length,
              itemBuilder: (_, i) {
                final p = profs[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    title: Text("${p['nomProfesseur']}"),
                    subtitle: Text("Spécialité : ${p['specialite']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _openForm(prof: p),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ApiService.deleteItem(
                              "/professeurs/${p['idProfesseur']}",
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
