import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';

class AssessmentScreen extends StatefulWidget {
  final Classroom classroom;
  const AssessmentScreen({super.key, required this.classroom});
  @override State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  final ar = AssessmentRepository(); final sr = StudentRepository();
  List<Assessment> assessments = []; List<Student> students = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { final a = await ar.all(widget.classroom.id!); final s = await sr.all(widget.classroom.id!); if (mounted) setState(() { assessments = a; students = s; loading = false; }); }

  Future<void> add([Assessment? current]) async {
    final title = TextEditingController(text: current?.title ?? '');
    final date = TextEditingController(text: current?.date ?? DateTime.now().toIso8601String().substring(0, 10));
    final description = TextEditingController(text: current?.description ?? '');
    final criteria = TextEditingController(text: current?.criteria ?? '');
    final maxValue = TextEditingController(text: (current?.maxValue ?? 10).toString());
    final subject = TextEditingController(text: current?.subject ?? widget.classroom.subject);
    final period = TextEditingController(text: current?.period ?? '');
    final notes = TextEditingController(text: current?.notes ?? '');
    String type = current?.assessmentType ?? 'prova';
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
      title: Text(current == null ? 'Nova avaliação' : 'Editar avaliação'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Título *')),
        DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'Tipo'), items: const [DropdownMenuItem(value: 'prova', child: Text('Prova')), DropdownMenuItem(value: 'trabalho', child: Text('Trabalho')), DropdownMenuItem(value: 'atividade', child: Text('Atividade'))], onChanged: (v) { if (v != null) refresh(() => type = v); }),
        Row(children: [Expanded(child: TextField(controller: date, decoration: const InputDecoration(labelText: 'Data (AAAA-MM-DD)'))), IconButton(tooltip: 'Escolher data', onPressed: () async { final initial = DateTime.tryParse(date.text) ?? DateTime.now(); final picked = await showDatePicker(context: ctx, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100)); if (picked != null) refresh(() => date.text = picked.toIso8601String().substring(0, 10)); }, icon: const Icon(Icons.calendar_month))]),
        TextField(controller: maxValue, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Valor máximo (ex.: 10)')),
        TextField(controller: subject, decoration: const InputDecoration(labelText: 'Disciplina')),
        TextField(controller: period, decoration: const InputDecoration(labelText: 'Bimestre / período')),
        TextField(controller: description, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Descrição')),
        TextField(controller: criteria, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Critérios de avaliação')),
        TextField(controller: notes, minLines: 1, maxLines: 3, decoration: const InputDecoration(labelText: 'Observações')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')), FilledButton.icon(onPressed: () async {
        final value = double.tryParse(maxValue.text.replaceAll(',', '.'));
        if (title.text.trim().isEmpty || DateTime.tryParse(date.text.trim()) == null || value == null || value <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe título, data válida e valor máximo maior que zero.'))); return; }
        await ar.save(Assessment(id: current?.id, classroomId: widget.classroom.id, title: title.text.trim(), date: date.text.trim(), description: description.text.trim(), criteria: criteria.text.trim(), maxValue: value, assessmentType: type, subject: subject.text.trim(), period: period.text.trim(), notes: notes.text.trim()));
        if (ctx.mounted) Navigator.pop(ctx); await load();
      }, icon: const Icon(Icons.save), label: const Text('Salvar e adicionar ao calendário'))],
    )));
    for (final c in [title, date, description, criteria, maxValue, subject, period, notes]) { c.dispose(); }
  }

  Future<void> grades(Assessment assessment) async {
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre alunos antes de lançar notas.')),
      );
      return;
    }

    final saved = await ar.gradesForAssessment(assessment.id!);
    final controllers = <int, TextEditingController>{
      for (final student in students)
        student.id!: TextEditingController(
          text: saved[student.id]?.toString() ?? '',
        ),
    };
    var saving = false;

    try {
      final done = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: Text('Notas • ${assessment.title}'),
                content: SizedBox(
                  width: 520,
                  height: 480,
                  child: ListView(
                    children: students.map((student) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: controllers[student.id],
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: student.name,
                            suffixText: '/ ${assessment.maxValue}',
                            helperText: saved.containsKey(student.id)
                                ? 'Nota salva: ${saved[student.id]}'
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final values = <int, double>{};
                            for (final student in students) {
                              final raw = controllers[student.id]!.text.trim();
                              if (raw.isEmpty) continue;
                              final value = double.tryParse(
                                raw.replaceAll(',', '.'),
                              );
                              if (value == null ||
                                  value < 0 ||
                                  value > assessment.maxValue) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'A nota de ${student.name} deve ficar entre 0 e ${assessment.maxValue}.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              values[student.id!] = value;
                            }

                            setDialogState(() => saving = true);
                            try {
                              for (final student in students) {
                                final value = values[student.id];
                                if (value == null) continue;
                                await ar.saveGrade(
                                  Grade(
                                    assessmentId: assessment.id!,
                                    studentId: student.id!,
                                    value: value,
                                  ),
                                );
                              }
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                            } catch (error) {
                              if (dialogContext.mounted) {
                                setDialogState(() => saving = false);
                              }
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Erro ao salvar notas: $error'),
                                  ),
                                );
                              }
                            }
                          },
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(saving ? 'Salvando...' : 'Salvar notas'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (done == true) {
        await load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notas salvas.')),
          );
        }
      }
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> showGradeSummary(Assessment a) async {
    final grades = await ar.gradesWithStudents(a.id!);
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text('Notas registradas • ${a.title}'), content: SizedBox(width: 480, child: grades.isEmpty ? const Text('Nenhuma nota lançada ainda.') : ListView(shrinkWrap: true, children: grades.map((g) => ListTile(title: Text('${g['student_name']}'), trailing: Text('${(g['value'] as num).toStringAsFixed(1)} / ${a.maxValue}'))).toList())), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))]));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Avaliações • ${widget.classroom.name}')),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => add(), icon: const Icon(Icons.add), label: const Text('Nova avaliação')),
    body: loading ? const Center(child: CircularProgressIndicator()) : assessments.isEmpty ? const Center(child: Text('Nenhuma avaliação cadastrada. Crie uma prova, trabalho ou atividade.')) : ListView.separated(padding: const EdgeInsets.all(16), itemCount: assessments.length, itemBuilder: (context, i) {
      final a = assessments[i];
      return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(a.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))), PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') add(a); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Editar avaliação'))])]),
        Text('${a.assessmentType.toUpperCase()} • ${a.date} • Valor: ${a.maxValue} ${a.subject == null || a.subject!.isEmpty ? '' : '• ${a.subject}'}'),
        if (a.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(a.description)),
        if ((a.criteria ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Critérios: ${a.criteria}')),
        const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: [FilledButton.tonalIcon(onPressed: () => grades(a), icon: const Icon(Icons.edit_note), label: const Text('Lançar / editar notas')), OutlinedButton.icon(onPressed: () => showGradeSummary(a), icon: const Icon(Icons.visibility_outlined), label: const Text('Consultar notas'))]),
      ])));
    }, separatorBuilder: (_, __) => const SizedBox(height: 8)),
  );
}
