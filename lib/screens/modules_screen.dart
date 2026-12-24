import 'package:flutter/material.dart';

import '../services/api_service.dart';

class ModulesScreen extends StatefulWidget {
  const ModulesScreen({super.key});

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen> {
  List<dynamic> modules = [];
  List<dynamic> filieres = [];
  List<dynamic> profs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    modules = await ApiService.getList("/modules");
    filieres = await ApiService.getList("/filieres");
    profs = await ApiService.getList("/professeurs");
    setState(() => loading = false);
  }

  void _openForm({Map<String, dynamic>? module}) {
    final nomCtrl = TextEditingController(text: module?["nomModule"] ?? "");
    final coefCtrl = TextEditingController(
      text: module != null ? "${module['coefficient']}" : "2.0",
    );
    int? idFil =
        module?["filiere"]?["idFiliere"] ??
        (filieres.isNotEmpty ? filieres.first["idFiliere"] : null);
    int? idProf =
        module?["professeur"]?["idProfesseur"] ??
        (profs.isNotEmpty ? profs.first["idProfesseur"] : null);

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(module == null ? "Ajouter un module" : "Modifier"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(labelText: "Nom du module"),
                ),
                TextField(
                  controller: coefCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Coefficient"),
                ),
                DropdownButtonFormField<int>(
                  value: idFil,
                  decoration: const InputDecoration(labelText: "Filière"),
                  items: filieres
                      .map(
                        (f) => DropdownMenuItem<int>(
                          value: f["idFiliere"],
                          child: Text("${f['codeFiliere']}"),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => idFil = v),
                ),
                DropdownButtonFormField<int>(
                  value: idProf,
                  decoration: const InputDecoration(labelText: "Professeur"),
                  items: profs
                      .map(
                        (p) => DropdownMenuItem<int>(
                          value: p["idProfesseur"],
                          child: Text("${p['nomProfesseur']}"),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => idProf = v),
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
                  "nomModule": nomCtrl.text,
                  "coefficient": double.tryParse(coefCtrl.text) ?? 1.0,
                  "filiere": idFil != null ? {"idFiliere": idFil} : null,
                  "professeur": idProf != null
                      ? {"idProfesseur": idProf}
                      : null,
                };
                if (module == null) {
                  await ApiService.postItem("/modules", body);
                } else {
                  await ApiService.putItem(
                    "/modules/${module['idModule']}",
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
      appBar: AppBar(title: const Text("Gestion des Modules")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: modules.length,
              itemBuilder: (_, i) {
                final m = modules[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ListTile(
                    title: Text(
                      "${m['nomModule']} (Coef: ${m['coefficient']})",
                    ),
                    subtitle: Text(
                      "Filière: ${m['filiere']?['codeFiliere'] ?? '-'} • Prof: ${m['professeur']?['nomProfesseur'] ?? '-'}",
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _openForm(module: m),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ApiService.deleteItem(
                              "/modules/${m['idModule']}",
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
