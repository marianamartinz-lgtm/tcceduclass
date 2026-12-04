import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/models.dart';
import '../../core/database/database_helper.dart';
import '../../repositories/repositories.dart';
import '../assessment/assessment_screen.dart';

class ClassroomScreen extends StatefulWidget {
  final School school;
  const ClassroomScreen({super.key, required this.school});
  @override State<ClassroomScreen> createState() => _ClassroomScreenState();
}

class _ClassroomScreenState extends State<ClassroomScreen> {
  final repo = ClassroomRepository();
  List<Classroom> items = [];
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final data = await repo.all(widget.school.id!); if (mounted) setState(() => items = data); }

  Future<void> edit([Classroom? item]) async {
    final name = TextEditingController(text: item?.name ?? '');
    final grade = TextEditingController(text: item?.grade ?? '');
    final subject = TextEditingController(text: item?.subject ?? '');
    final year = TextEditingController(text: item?.schoolYear ?? DateTime.now().year.toString());
    final teacher = TextEditingController(text: item?.teacherName ?? '');
    final scheduleControllers = <Map<String, TextEditingController>>[];

    void addSchedule({String day = 'Segunda-feira', String start = '07:00', String end = '07:50'}) {
      scheduleControllers.add({
        'day': TextEditingController(text: day),
        'start': TextEditingController(text: start),
        'end': TextEditingController(text: end),
      });
    }

    if (item?.schedules.isNotEmpty == true) {
      for (final schedule in item!.schedules) {
        addSchedule(day: schedule.dayOfWeek, start: schedule.startTime, end: schedule.endTime);
      }
    } else {
      final oldDays = (item?.daysOfWeek ?? 'Segunda-feira').split(',');
      addSchedule(
        day: oldDays.first.trim().isEmpty ? 'Segunda-feira' : oldDays.first.trim(),
        start: item?.startTime ?? '07:00',
        end: item?.endTime ?? '07:50',
      );
    }

    var saving = false;
    try {
      final savedClassroomId = await showDialog<int>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refreshDialog) => AlertDialog(
            title: Text(item == null ? 'Nova turma' : 'Editar turma'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Nome da turma *')),
                    TextField(controller: grade, decoration: const InputDecoration(labelText: 'Série / ano')),
                    TextField(controller: subject, decoration: const InputDecoration(labelText: 'Disciplina *')),
                    TextField(controller: year, decoration: const InputDecoration(labelText: 'Ano letivo')),
                    TextField(controller: teacher, decoration: const InputDecoration(labelText: 'Professor(a)')),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Text('Horários da turma', style: TextStyle(fontWeight: FontWeight.w800))),
                        TextButton.icon(
                          onPressed: saving ? null : () => refreshDialog(() => addSchedule(day: 'Terça-feira')),
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar dia/horário'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...List.generate(scheduleControllers.length, (index) {
                      final row = scheduleControllers[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text('Aula ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700))),
                                  IconButton(
                                    tooltip: 'Remover horário',
                                    onPressed: scheduleControllers.length <= 1 || saving
                                        ? null
                                        : () => refreshDialog(() {
                                              final removed = scheduleControllers.removeAt(index);
                                              for (final controller in removed.values) { controller.dispose(); }
                                            }),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              TextField(controller: row['day'], decoration: const InputDecoration(labelText: 'Dia da semana', hintText: 'Ex.: Segunda-feira')),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: row['start'], keyboardType: TextInputType.datetime, decoration: const InputDecoration(labelText: 'Início', hintText: '07:00'))),
                                  const SizedBox(width: 12),
                                  Expanded(child: TextField(controller: row['end'], keyboardType: TextInputType.datetime, decoration: const InputDecoration(labelText: 'Fim', hintText: '07:50'))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const Text('Cadastre um horário para cada dia em que a turma tem aula.'),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: saving ? null : () async {
                  final validSchedules = <ClassroomSchedule>[];
                  for (final row in scheduleControllers) {
                    final day = row['day']!.text.trim();
                    final start = row['start']!.text.trim();
                    final end = row['end']!.text.trim();
                    if (day.isEmpty || start.isEmpty || end.isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Preencha dia, início e fim de todos os horários.')));
                      return;
                    }
                    validSchedules.add(ClassroomSchedule(dayOfWeek: day, startTime: start, endTime: end));
                  }
                  if (name.text.trim().isEmpty || subject.text.trim().isEmpty) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Informe o nome da turma e a disciplina.')));
                    return;
                  }
                  refreshDialog(() => saving = true);
                  try {
                    final first = validSchedules.first;
                    final allDays = validSchedules.map((s) => s.dayOfWeek).join(', ');
                    final savedId = await repo.save(Classroom(
                      id: item?.id,
                      schoolId: widget.school.id,
                      name: name.text.trim(),
                      grade: grade.text.trim(),
                      subject: subject.text.trim(),
                      daysOfWeek: allDays,
                      startTime: first.startTime,
                      endTime: first.endTime,
                      schoolYear: year.text.trim(),
                      teacherName: teacher.text.trim(),
                      schedules: validSchedules,
                    ));
                    if (dialogContext.mounted) Navigator.pop(dialogContext, savedId);
                  } catch (error) {
                    refreshDialog(() => saving = false);
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('Não foi possível salvar a turma: $error')));
                    }
                  }
                },
                icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                label: Text(saving ? 'Salvando...' : 'Salvar turma'),
              ),
            ],
          ),
        ),
      );
      if (savedClassroomId != null && mounted) {
        // Atualiza a lista antes de abrir os alunos, para a turma já aparecer
        // na tela anterior quando o usuário voltar.
        await load();

        // Busca a turma recém-gravada diretamente no banco. Não depende do
        // estado da tela nem de extensões como firstOrNull.
        if (item == null && mounted) {
          final createdClassroom = await repo.byId(savedClassroomId);
          if (!mounted) return;
          if (createdClassroom == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('A turma foi salva, mas não foi possível carregá-la. Atualize a lista.')),
            );
            return;
          }
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StudentsScreen(classroom: createdClassroom),
            ),
          );
          if (mounted) await load();
        }
      }
    } finally {
      for (final controller in [name, grade, subject, year, teacher]) { controller.dispose(); }
      for (final row in scheduleControllers) {
        for (final controller in row.values) { controller.dispose(); }
      }
    }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.school.name)),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('Nova turma')),
    body: items.isEmpty ? const Center(child: Text('Nenhuma turma cadastrada. Use “Nova turma” para começar.')) : ListView.separated(padding: const EdgeInsets.all(16), itemCount: items.length, itemBuilder: (context, i) {
      final item = items[i];
      final schedule = item.schedules.isNotEmpty
          ? item.schedules.map((s) => '${s.dayOfWeek}: ${s.startTime}–${s.endTime}').join(' • ')
          : [item.daysOfWeek, if ((item.startTime ?? '').isNotEmpty) '${item.startTime}–${item.endTime ?? ''}'].whereType<String>().where((s) => s.trim().isNotEmpty).join(' • ');
      return Card(child: ListTile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentsScreen(classroom: item))).then((_) => load()),
        leading: const CircleAvatar(child: Icon(Icons.groups_outlined)), title: Text(item.name),
        subtitle: Text([item.grade, item.subject, schedule, item.schoolYear].where((s) => s != null && s.trim().isNotEmpty).join(' • ')),
        trailing: PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') edit(item); else if (value == 'assessment') Navigator.push(context, MaterialPageRoute(builder: (_) => AssessmentScreen(classroom: item))); else if (value == 'delete') _delete(item); }, itemBuilder: (_) => const [PopupMenuItem(value: 'assessment', child: Text('Avaliações e notas')), PopupMenuItem(value: 'edit', child: Text('Editar turma/horário')), PopupMenuItem(value: 'delete', child: Text('Excluir turma'))]),
      ));
    }, separatorBuilder: (_, __) => const SizedBox(height: 8)),
  );
  Future<void> _delete(Classroom c) async { final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Excluir turma?'), content: Text('A turma ${c.name} e os dados relacionados serão removidos.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))])); if (ok == true) { await repo.delete(c.id!); await load(); } }
}

class StudentsScreen extends StatefulWidget {
  final Classroom classroom;
  const StudentsScreen({super.key, required this.classroom});
  @override State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final repo = StudentRepository(); final attendance = AttendanceRepository();
  List<Student> students = []; Map<String, int> summary = {}; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final s = await repo.all(widget.classroom.id!); final sum = await attendance.summary(widget.classroom.id!); if (mounted) setState(() { students = s; summary = sum; loading = false; }); }

  Future<void> editStudent([Student? student]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _StudentEditorDialog(
        student: student,
        onSave: (name, email) => repo.save(Student(
          id: student?.id,
          classroomId: widget.classroom.id,
          name: name,
          email: email,
        )),
      ),
    );
    if (saved == true && mounted) {
      await load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(student == null ? 'Aluno cadastrado com sucesso.' : 'Aluno atualizado com sucesso.')),
        );
      }
    }
  }

  Future<void> importList() async {
    final input = TextEditingController();
    try {
      final text = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Importar lista de alunos'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cole uma lista do Word, Excel ou CSV. Cada linha deve ter um aluno. '
                  'Se houver e-mail ou outras colunas, o nome será lido da primeira coluna. '
                  'Cabeçalhos como “nome” serão ignorados.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: input,
                  minLines: 5,
                  maxLines: 10,
                  autofocus: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Nome;E-mail\nAna Silva;ana@email.com\nBruno Souza',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, input.text),
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Importar alunos'),
            ),
          ],
        ),
      );
      if (text == null || text.trim().isEmpty || !mounted) return;

      // Lê a primeira coluna respeitando campos entre aspas no CSV.
      final names = <String>[];
      for (final line in text.split(RegExp(r'\r?\n'))) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        final delimiter = trimmed.contains(';') ? ';' : ',';
        final fields = <String>[];
        final buffer = StringBuffer();
        var quoted = false;
        for (var i = 0; i < trimmed.length; i++) {
          final char = trimmed[i];
          if (char == '"') {
            if (quoted && i + 1 < trimmed.length && trimmed[i + 1] == '"') {
              buffer.write('"');
              i++;
            } else {
              quoted = !quoted;
            }
          } else if (char == delimiter && !quoted) {
            fields.add(buffer.toString().trim());
            buffer.clear();
          } else {
            buffer.write(char);
          }
        }
        fields.add(buffer.toString().trim());
        final name = fields.first.trim();
        if (name.isEmpty || const ['nome', 'name', 'aluno', 'aluna']
            .contains(name.toLowerCase())) continue;
        names.add(name);
      }

      if (names.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não encontrei nomes para importar. Confira o conteúdo da lista.')),
        );
        return;
      }

      final count = await repo.importNames(widget.classroom.id!, names);
      await load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count aluno(s) adicionado(s) à turma. A lista já foi atualizada.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível importar a lista: $e')),
        );
      }
    } finally {
      input.dispose();
    }
  }

  Future<void> exportList() async {
    final database = await DatabaseHelper.instance.database;
    final schoolRows = await database.query('schools', columns: ['name'], where: 'id=?', whereArgs: [widget.classroom.schoolId], limit: 1);
    final schoolName = schoolRows.isEmpty ? 'Escola não identificada' : schoolRows.first['name']?.toString() ?? '';
    final lines = <String>['Escola;Turma;Disciplina;Dias;Horário;Nome;E-mail'];
    for (final s in students) { lines.add([schoolName, widget.classroom.name, widget.classroom.subject, widget.classroom.daysOfWeek ?? '', '${widget.classroom.startTime ?? ''}-${widget.classroom.endTime ?? ''}', s.name, s.email].map(_csv).join(';')); }
    await Clipboard.setData(ClipboardData(text: lines.join('\r\n')));
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: const Text('Lista exportada'), content: const Text('A lista CSV identificada com escola, turma, disciplina e horário foi copiada para a área de transferência. Cole no Excel ou Bloco de Notas e salve como .csv.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')), FilledButton(onPressed: () async { await Clipboard.setData(ClipboardData(text: lines.join('\r\n'))); if (ctx.mounted) Navigator.pop(ctx); }, child: const Text('Copiar novamente'))]));
  }
  String _csv(String value) { final escaped = value.replaceAll('\"', '\"\"'); return '\"$escaped\"'; }

  Future<void> takeAttendance() async {
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre alunos antes de fazer a chamada.')),
      );
      return;
    }
    DateTime date = DateTime.now();
    final statuses = <int, String>{for (final student in students) student.id!: 'present'};
    final notes = <int, String>{};
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Chamada da turma'),
          content: SizedBox(
            width: 560,
            height: 480,
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Text(
                    'Data: ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final chosen = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (chosen != null) refresh(() => date = chosen);
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Alterar'),
                ),
              ]),
              Expanded(
                child: ListView(
                  children: students.map((student) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(student.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Wrap(spacing: 4, children: [
                            _statusButton('Presente', 'present', student, statuses, refresh),
                            _statusButton('Falta', 'absent', student, statuses, refresh),
                            _statusButton('Justificada', 'justified', student, statuses, refresh),
                          ]),
                          if (statuses[student.id] == 'justified')
                            TextField(
                              decoration: const InputDecoration(labelText: 'Motivo da justificativa'),
                              onChanged: (value) => notes[student.id!] = value,
                            ),
                        ],
                      ),
                    ),
                  )).toList(),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton.icon(
              onPressed: () async {
                final formattedDate = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                await attendance.saveSession(
                  classroomId: widget.classroom.id!,
                  date: formattedDate,
                  subject: widget.classroom.subject,
                  statuses: statuses,
                  notes: notes,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              icon: const Icon(Icons.save),
              label: const Text('Salvar chamada'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chamada salva no banco de dados.')),
        );
      }
    }
  }

  Widget _statusButton(String label, String value, Student s, Map<int, String> statuses, StateSetter refresh) => ChoiceChip(label: Text(label), selected: statuses[s.id] == value, onSelected: (_) => refresh(() => statuses[s.id!] = value));

  Future<void> showHistory() async { final history = await attendance.history(widget.classroom.id!); if (!mounted) return; await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: const Text('Histórico de chamadas'), content: SizedBox(width: 520, child: history.isEmpty ? const Text('Nenhuma chamada salva ainda.') : ListView(shrinkWrap: true, children: history.map((h) => ListTile(leading: const Icon(Icons.event_note), title: Text('${h['date']} • ${h['subject'] ?? ''}'), subtitle: Text('Presentes: ${h['present_count'] ?? 0} • Faltas: ${h['absent_count'] ?? 0} • Justificadas: ${h['justified_count'] ?? 0}'), trailing: Text('${h['marked']} marcados'))).toList())), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))])); }
  Future<void> showReports() async { final rows = await repo.reportRows(widget.classroom.id!); if (!mounted) return; await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text('Relatório • ${widget.classroom.name}'), content: SizedBox(width: 600, child: rows.isEmpty ? const Text('Ainda não há alunos cadastrados.') : ListView(shrinkWrap: true, children: rows.map((r) { final total = (r['attendance_total'] as num?)?.toInt() ?? 0; final present = (r['present_total'] as num?)?.toInt() ?? 0; final justified = (r['justified_total'] as num?)?.toInt() ?? 0; final avg = (r['average_grade'] as num?)?.toDouble(); final freq = total == 0 ? null : (present + justified) / total * 100; return ListTile(title: Text('${r['name']}'), subtitle: Text('Frequência: ${freq == null ? 'sem chamadas' : '${freq.toStringAsFixed(1)}%'} • Média: ${avg?.toStringAsFixed(2) ?? 'sem notas'} • Avaliações: ${r['grades_total'] ?? 0}')); }).toList())), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))])); }

  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.classroom.name), bottom: PreferredSize(preferredSize: const Size.fromHeight(40), child: Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('Presenças: ${summary['present'] ?? 0} • Faltas: ${summary['absent'] ?? 0} • Justificadas: ${summary['justified'] ?? 0}', style: Theme.of(context).textTheme.bodyMedium)))),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => editStudent(), icon: const Icon(Icons.person_add_alt_1), label: const Text('Novo aluno')),
    body: loading ? const Center(child: CircularProgressIndicator()) : Column(children: [Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 0), child: Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(onPressed: importList, icon: const Icon(Icons.upload_file), label: const Text('Importar lista')), OutlinedButton.icon(onPressed: exportList, icon: const Icon(Icons.download), label: const Text('Exportar CSV')), FilledButton.tonalIcon(onPressed: takeAttendance, icon: const Icon(Icons.fact_check), label: const Text('Fazer chamada')), OutlinedButton.icon(onPressed: showHistory, icon: const Icon(Icons.history), label: const Text('Histórico')), OutlinedButton.icon(onPressed: showReports, icon: const Icon(Icons.assessment_outlined), label: const Text('Relatórios'))])), Expanded(child: students.isEmpty ? const Center(child: Text('Nenhum aluno cadastrado. Cadastre individualmente ou importe uma lista.')) : ListView.separated(padding: const EdgeInsets.all(16), itemCount: students.length, itemBuilder: (context, i) { final s = students[i]; return Card(child: ListTile(leading: CircleAvatar(child: Text(s.name.isEmpty ? '?' : s.name.trim()[0].toUpperCase())), title: Text(s.name), subtitle: Text(s.email), trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') editStudent(s); else if (v == 'delete') _deleteStudent(s); else if (v == 'report') showStudentReport(s); }, itemBuilder: (_) => const [PopupMenuItem(value: 'report', child: Text('Relatório individual')), PopupMenuItem(value: 'edit', child: Text('Editar')), PopupMenuItem(value: 'delete', child: Text('Excluir'))]))); }, separatorBuilder: (_, __) => const SizedBox(height: 6))) ]));
  Future<void> showStudentReport(Student student) async {
    final rows = await repo.reportRows(widget.classroom.id!);
    final matching = rows.where((r) => r['id'] == student.id);
    final row = matching.isEmpty ? null : matching.first;
    final records = await (await DatabaseHelper.instance.database).rawQuery('SELECT ar.status, ss.date FROM attendance_records ar JOIN attendance_sessions ss ON ss.id=ar.session_id WHERE ar.student_id=? AND ss.classroom_id=? UNION ALL SELECT a.status, a.date FROM attendances a WHERE a.student_id=? AND NOT EXISTS (SELECT 1 FROM attendance_sessions ss WHERE ss.classroom_id=? AND ss.date=a.date) ORDER BY date DESC', [student.id, widget.classroom.id, student.id, widget.classroom.id]);
    final gradeRows = await (await DatabaseHelper.instance.database).rawQuery('SELECT a.title, a.date, a.max_value, g.value FROM grades g JOIN assessments a ON a.id=g.assessment_id WHERE g.student_id=? AND a.classroom_id=? ORDER BY a.date DESC', [student.id, widget.classroom.id]);
    final total = records.length;
    final present = records.where((r) => r['status'] == 'present').length;
    final justified = records.where((r) => r['status'] == 'justified').length;
    final frequency = total == 0 ? null : (present + justified) / total * 100;
    final average = (row?['average_grade'] as num?)?.toDouble();
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text('Relatório individual • ${student.name}'), content: SizedBox(width: 540, child: ListView(shrinkWrap: true, children: [
      ListTile(title: const Text('Turma / disciplina'), subtitle: Text('${widget.classroom.name} • ${widget.classroom.subject}')),
      ListTile(title: const Text('Frequência'), trailing: Text(frequency == null ? 'Sem chamadas' : '${frequency.toStringAsFixed(1)}%'), subtitle: Text('$present presenças • ${records.where((r) => r['status'] == 'absent').length} faltas • $justified justificadas')),
      ListTile(title: const Text('Média das notas'), trailing: Text(average?.toStringAsFixed(2) ?? 'Sem notas')),
      const Divider(), const Padding(padding: EdgeInsets.all(8), child: Text('Notas por avaliação', style: TextStyle(fontWeight: FontWeight.w800))),
      if (gradeRows.isEmpty) const ListTile(title: Text('Nenhuma nota lançada')) else ...gradeRows.map((g) => ListTile(title: Text(g['title'].toString()), subtitle: Text(g['date'].toString()), trailing: Text('${(g['value'] as num).toStringAsFixed(1)} / ${(g['max_value'] as num).toStringAsFixed(1)}'))),
    ])), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))]));
  }

  Future<void> _deleteStudent(Student s) async { final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Excluir aluno?'), content: Text('Excluir ${s.name}?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir'))])); if (ok == true) { await repo.delete(s.id!); await load(); } }
}


class _StudentEditorDialog extends StatefulWidget {
  final Student? student;
  final Future<int> Function(String name, String email) onSave;
  const _StudentEditorDialog({required this.student, required this.onSave});

  @override
  State<_StudentEditorDialog> createState() => _StudentEditorDialogState();
}

class _StudentEditorDialogState extends State<_StudentEditorDialog> {
  late final TextEditingController name;
  late final TextEditingController email;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.student?.name ?? '');
    email = TextEditingController(text: widget.student?.email ?? '');
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (name.text.trim().isEmpty) {
      setState(() => error = 'Informe o nome completo do aluno.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await widget.onSave(name.text.trim(), email.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() { saving = false; error = 'Não foi possível salvar: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.student == null ? 'Cadastrar aluno' : 'Editar aluno'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nome completo *'),
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail / matrícula (opcional)'),
                onSubmitted: (_) { if (!saving) submit(); },
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: saving ? null : submit,
          icon: saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.save_outlined),
          label: Text(saving ? 'Salvando...' : 'Salvar aluno'),
        ),
      ],
    );
  }
}
