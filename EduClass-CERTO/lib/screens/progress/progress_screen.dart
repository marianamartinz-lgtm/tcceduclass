import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Map<String, int> counts = {};
  double average = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final db = await DatabaseHelper.instance.database;
    final schools = await _count(db, 'schools');
    final classrooms = await _count(db, 'classrooms');
    final students = await _count(db, 'students');
    final events = await _count(db, 'calendar_events');
    final grades = await db.rawQuery('SELECT AVG(value) AS average FROM grades');
    final result = (grades.first['average'] as num?)?.toDouble() ?? 0;
    if (!mounted) return;
    setState(() {
      average = result;
      counts = {
        'Escolas': schools,
        'Turmas': classrooms,
        'Alunos': students,
        'Eventos': events,
      };
    });
  }

  Future<int> _count(dynamic db, String table) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM $table');
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meu progresso')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Indicadores reais do seu banco local', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          ...counts.entries.map((entry) => Card(
                child: ListTile(
                  title: Text(entry.key),
                  trailing: Text('${entry.value}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                ),
              )),
          Card(
            child: ListTile(
              title: const Text('Média das notas'),
              subtitle: const Text('Calculada a partir das avaliações lançadas'),
              trailing: Text(average.toStringAsFixed(1), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Conquistas', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _achievement('Primeira escola', 'Cadastre uma escola', (counts['Escolas'] ?? 0) >= 1),
          _achievement('Primeira turma', 'Cadastre uma turma', (counts['Turmas'] ?? 0) >= 1),
          _achievement('Primeiro aluno', 'Cadastre um aluno', (counts['Alunos'] ?? 0) >= 1),
          _achievement('Organização', 'Cadastre 5 eventos', (counts['Eventos'] ?? 0) >= 5),
        ],
      ),
    );
  }

  Widget _achievement(String title, String subtitle, bool done) {
    return Card(
      child: ListTile(
        leading: Icon(done ? Icons.emoji_events : Icons.lock_outline),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: done ? const Icon(Icons.check_circle) : null,
      ),
    );
  }
}
