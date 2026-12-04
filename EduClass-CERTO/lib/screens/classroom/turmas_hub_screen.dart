import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import '../../services/auth_service.dart';
import '../classroom/classroom_screen.dart';

class TurmasHubScreen extends StatefulWidget {
  final int? initialSchoolId;
  const TurmasHubScreen({super.key, this.initialSchoolId});
  @override
  State<TurmasHubScreen> createState() => _TurmasHubScreenState();
}

class _TurmasHubScreenState extends State<TurmasHubScreen> {
  final _schools = SchoolRepository();
  final _classes = ClassroomRepository();
  final _auth = AuthService();
  List<School> schools = [];
  List<Classroom> classes = [];
  Map<int, int> counts = {};
  int? selectedSchool;
  bool loading = true;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant TurmasHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSchoolId != widget.initialSchoolId) {
      selectedSchool = widget.initialSchoolId;
      loading = true;
      load();
    }
  }

  Future<void> load() async {
    final generation = ++_loadGeneration;
    try {
      final user = await _auth.current();
      final list = user?.id == null
          ? <School>[]
          : await _schools.all(user!.id!);
      final preferred = widget.initialSchoolId;
      final chosen = list.any((s) => s.id == preferred)
          ? preferred
          : (list.any((s) => s.id == selectedSchool)
              ? selectedSchool
              : (list.isEmpty ? null : list.first.id));
      final cls = chosen == null ? <Classroom>[] : await _classes.all(chosen);
      final db = await DatabaseHelper.instance.database;
      final nextCounts = <int, int>{};
      for (final c in cls) {
        final rows = await db.rawQuery(
          'SELECT COUNT(*) AS total FROM students WHERE classroom_id=? AND active=1',
          [c.id],
        );
        nextCounts[c.id!] = (rows.first['total'] as num?)?.toInt() ?? 0;
      }
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        schools = list;
        selectedSchool = chosen;
        classes = cls;
        counts = nextCounts;
        loading = false;
      });
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> openSchool(School s) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ClassroomScreen(school: s)));
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final school = schools.where((s) => s.id == selectedSchool).firstOrNull;
    return Scaffold(
      backgroundColor: const Color(0xFFF3F7FC),
      floatingActionButton: school == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => openSchool(school),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar turma'),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF123D70), Color(0xFF218FAD)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'EDUCLASS • ORGANIZAÇÃO ACADÊMICA',
                        style: TextStyle(
                          color: Color(0xFFB9F5F0),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Turmas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${classes.length} turma(s) • ${counts.values.fold<int>(0, (a, b) => a + b)} aluno(s) ativos',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Escolher escola',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (school != null)
                      FilledButton.icon(
                        onPressed: () => openSchool(school),
                        icon: const Icon(Icons.add_business),
                        label: const Text('Adicionar turma'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (schools.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Cadastre uma escola na seção “Escolas” para começar.',
                      ),
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: selectedSchool,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.school_outlined),
                      labelText: 'Escola',
                    ),
                    items: schools
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setState(() => selectedSchool = v);
                      load();
                    },
                  ),
                const SizedBox(height: 20),
                if (school != null)
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.apartment)),
                      title: Text(
                        school.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        [
                          school.city,
                          school.state,
                        ].where((v) => v.isNotEmpty).join(' • '),
                      ),
                      trailing: Text('${classes.length} turmas'),
                    ),
                  ),
                const SizedBox(height: 12),
                if (classes.isEmpty && school != null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(26),
                      child: Column(
                        children: [
                          Icon(Icons.groups_outlined, size: 42),
                          SizedBox(height: 10),
                          Text(
                            'Nenhuma turma cadastrada',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Use “Adicionar turma” para cadastrar série, disciplina, ano e horários.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...classes.map(
                    (c) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.groups_rounded),
                        ),
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${c.grade.isEmpty ? 'Série não informada' : c.grade} • ${c.schoolYear ?? 'Ano não informado'}\n${c.subject} • ${c.schedules.isNotEmpty ? c.schedules.map((s) => '${s.dayOfWeek} ${s.startTime}–${s.endTime}').join(' | ') : '${c.daysOfWeek ?? ''} ${c.startTime ?? ''}–${c.endTime ?? ''}'}\n${counts[c.id] ?? 0} aluno(s)',
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => StudentsScreen(classroom: c)),
                          );
                          await load();
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 70),
              ],
            ),
    );
  }
}
