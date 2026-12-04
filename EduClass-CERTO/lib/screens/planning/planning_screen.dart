import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/database/repository_base.dart';
import '../calendar/calendar_screen.dart';

const _blue = Color(0xFF2166B2);
const _navy = Color(0xFF123D70);
const _teal = Color(0xFF21A6A1);

class PlanningScreen extends StatelessWidget {
  const PlanningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F7FC),
        appBar: AppBar(
          title: const Text('Central de planejamento'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.calendar_month_outlined), text: 'Agenda'),
            Tab(icon: Icon(Icons.auto_awesome_mosaic_outlined), text: 'Meu plano'),
          ]),
        ),
        body: const TabBarView(children: [CalendarScreen(), PlanningList()]),
      ),
    );
  }
}

class PlanningList extends StatefulWidget {
  const PlanningList({super.key});
  @override
  State<PlanningList> createState() => _PlanningListState();
}

class _PlanningListState extends State<PlanningList> {
  final DatabaseRepository db = DatabaseRepository();
  List<Map<String, Object?>> items = [];
  bool loading = true;
  String filter = 'Todas';

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final result = await db.allPlanning();
      if (mounted) setState(() { items = result; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Map<String, dynamic> meta(Map<String, Object?> item) {
    try {
      final value = jsonDecode(item['content']?.toString() ?? '');
      if (value is Map<String, dynamic> && value['_educlass_plan'] == true) return value;
    } catch (_) {}
    return {'_educlass_plan': true, 'details': item['content'] ?? '', 'category': 'Aula', 'priority': 'Média', 'done': false};
  }

  String dateLabel(Object? raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '');
    if (d == null) return 'Sem prazo';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> add([Map<String, Object?>? existing]) async {
    final old = existing == null ? <String, dynamic>{} : meta(existing);
    final title = TextEditingController(text: existing?['title']?.toString() ?? '');
    final details = TextEditingController(text: old['details']?.toString() ?? '');
    String category = old['category']?.toString() ?? 'Aula';
    String priority = old['priority']?.toString() ?? 'Média';
    DateTime? deadline = DateTime.tryParse(existing?['date']?.toString() ?? '');
    String? error;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            title: Text(existing == null ? 'Novo plano de aula' : 'Editar planejamento'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Título *', prefixIcon: Icon(Icons.title_rounded), hintText: 'Ex.: Aula de frações')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Tipo de atividade', prefixIcon: Icon(Icons.category_outlined)),
                    items: const ['Aula', 'Avaliação', 'Correção', 'Reunião', 'Material didático', 'Projeto', 'Administrativo', 'Lembrete'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                    onChanged: (v) => refresh(() => category = v ?? category),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: priority,
                    decoration: const InputDecoration(labelText: 'Prioridade', prefixIcon: Icon(Icons.flag_outlined)),
                    items: const ['Baixa', 'Média', 'Alta', 'Urgente'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                    onChanged: (v) => refresh(() => priority = v ?? priority),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(context: context, initialDate: deadline ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 5));
                        if (picked != null) refresh(() => deadline = picked);
                      },
                      icon: const Icon(Icons.event_available_outlined),
                      label: Text(deadline == null ? 'Adicionar prazo' : 'Prazo: ${dateLabel(deadline!.toIso8601String())}'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: details, maxLines: 4, decoration: const InputDecoration(labelText: 'Anotações e etapas', alignLabelWithHint: true, hintText: 'Objetivos, materiais, atividades, adaptações...')),
                  if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Colors.red))),
                ]),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton.icon(
                onPressed: () async {
                  if (title.text.trim().isEmpty) { refresh(() => error = 'Digite um título para salvar.'); return; }
                  final content = jsonEncode({'_educlass_plan': true, 'details': details.text.trim(), 'category': category, 'priority': priority, 'done': old['done'] == true});
                  final professorId = await db.currentProfessorId;
                  if (professorId == null) { refresh(() => error = 'Faça login novamente para salvar.'); return; }
                  final values = <String, Object?>{'professor_id': professorId, 'title': title.text.trim(), 'content': content, 'date': deadline?.toIso8601String()};
                  try {
                    final database = await db.db;
                    if (existing == null) {
                      await database.insert('planning', values);
                    } else {
                      final changed = await database.update('planning', values, where: 'id = ? AND professor_id = ?', whereArgs: [existing['id'], professorId]);
                      if (changed == 0) throw StateError('Planejamento não pertence à conta atual.');
                    }
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    await load();
                  } catch (e) { refresh(() => error = 'Não foi possível salvar: $e'); }
                },
                icon: const Icon(Icons.save_outlined), label: const Text('Salvar plano'),
              ),
            ],
          ),
        ),
      );
    } finally {
      // Aguarda a animação de saída do diálogo antes de liberar os controllers.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      title.dispose();
      details.dispose();
    }
  }

  Future<void> toggleDone(Map<String, Object?> item) async {
    final data = meta(item)..['done'] = meta(item)['done'] != true;
    final professorId = await db.currentProfessorId;
    if (professorId == null) return;
    await (await db.db).update('planning', {'content': jsonEncode(data)}, where: 'id = ? AND professor_id = ?', whereArgs: [item['id'], professorId]);
    await load();
  }

  Future<void> deleteItem(Map<String, Object?> item) async {
    final professorId = await db.currentProfessorId;
    if (professorId == null) return;
    await (await db.db).delete('planning', where: 'id = ? AND professor_id = ?', whereArgs: [item['id'], professorId]);
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final plans = items.where((item) {
      final m = meta(item);
      if (filter == 'Pendentes') return m['done'] != true;
      if (filter == 'Concluídos') return m['done'] == true;
      if (filter == 'Urgentes') return m['priority'] == 'Urgente' || m['priority'] == 'Alta';
      return true;
    }).toList();
    final done = items.where((i) => meta(i)['done'] == true).length;
    final completion = items.isEmpty ? 0.0 : done / items.length;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 100), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [_navy, _blue, _teal]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('PAINEL DO PROFESSOR', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Planeje com clareza.\nEnsine com propósito.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24, height: 1.12)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _Metric(value: '${items.length}', label: 'Planos criados', icon: Icons.dashboard_customize_outlined)),
              const SizedBox(width: 10),
              Expanded(child: _Metric(value: '$done', label: 'Concluídos', icon: Icons.task_alt_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _Metric(value: '${items.length - done}', label: 'Em aberto', icon: Icons.pending_actions_rounded)),
            ]),
            const SizedBox(height: 16),
            ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: completion, minHeight: 6, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
            const SizedBox(height: 6),
            Text(items.isEmpty ? 'Crie seu primeiro plano para começar.' : '${(completion * 100).round()}% dos seus planos concluídos', style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 18),
        Row(children: [const Expanded(child: Text('Seu espaço de trabalho', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))), FilledButton.icon(onPressed: () => add(), icon: const Icon(Icons.add_rounded), label: const Text('Novo plano'))]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: ['Todas', 'Pendentes', 'Concluídos', 'Urgentes'].map((v) => ChoiceChip(label: Text(v), selected: filter == v, onSelected: (_) => setState(() => filter = v), selectedColor: const Color(0xFFDCE9FC))).toList()),
        const SizedBox(height: 16),
        if (loading) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (plans.isEmpty) _EmptyPlans(isEmpty: items.isEmpty, onAdd: add)
        else ...plans.map((item) => _PlanCard(item: item, data: meta(item), dateLabel: dateLabel, onToggle: () => toggleDone(item), onEdit: () => add(item), onDelete: () => deleteItem(item))),
        const SizedBox(height: 8),
        const _TipCard(),
      ]),
    );
  }
}

class _Metric extends StatelessWidget {
  final String value, label; final IconData icon;
  const _Metric({required this.value, required this.label, required this.icon});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(.13), borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: Colors.white70, size: 18), const SizedBox(height: 7), Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10))]));
}

class _PlanCard extends StatelessWidget {
  final Map<String, Object?> item; final Map<String, dynamic> data; final String Function(Object?) dateLabel; final VoidCallback onToggle, onEdit, onDelete;
  const _PlanCard({required this.item, required this.data, required this.dateLabel, required this.onToggle, required this.onEdit, required this.onDelete});
  @override Widget build(BuildContext context) {
    final done = data['done'] == true; final priority = data['priority']?.toString() ?? 'Média';
    final color = priority == 'Urgente' ? const Color(0xFFCC3545) : priority == 'Alta' ? const Color(0xFFE58A22) : priority == 'Baixa' ? _teal : _blue;
    return Container(margin: const EdgeInsets.only(bottom: 11), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: color.withOpacity(.18))), child: Padding(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Checkbox(value: done, onChanged: (_) => onToggle(), activeColor: _teal),
      const SizedBox(width: 6),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, runSpacing: 5, children: [_Pill(text: data['category']?.toString() ?? 'Aula', color: _blue), _Pill(text: priority, color: color)]),
        const SizedBox(height: 8),
        Text(item['title']?.toString() ?? 'Sem título', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, decoration: done ? TextDecoration.lineThrough : null, color: done ? Colors.black45 : null)),
        if ((data['details']?.toString() ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(data['details'].toString(), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 12))),
        const SizedBox(height: 8), Row(children: [Icon(Icons.event_outlined, size: 15, color: color), const SizedBox(width: 5), Text(dateLabel(item['date']), style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700))]),
      ])),
      PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); if (v == 'done') onToggle(); }, itemBuilder: (_) => [PopupMenuItem(value: 'done', child: Text(done ? 'Reabrir plano' : 'Marcar concluído')), const PopupMenuItem(value: 'edit', child: Text('Editar')), const PopupMenuItem(value: 'delete', child: Text('Excluir'))]),
    ])));
  }
}

class _Pill extends StatelessWidget {
  final String text; final Color color;
  const _Pill({required this.text, required this.color});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(30)), child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)));
}

class _EmptyPlans extends StatelessWidget {
  final bool isEmpty; final VoidCallback onAdd;
  const _EmptyPlans({required this.isEmpty, required this.onAdd});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: Column(children: [Icon(Icons.auto_awesome_outlined, size: 42, color: _blue), const SizedBox(height: 10), Text(isEmpty ? 'Seu planejamento começa aqui' : 'Nada nesta categoria', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), const SizedBox(height: 6), Text(isEmpty ? 'Organize aulas, avaliações, projetos, reuniões e prazos em um só lugar.' : 'Mude o filtro ou adicione um novo plano.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)), if (isEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Criar primeiro plano')))]));
}

class _TipCard extends StatelessWidget {
  const _TipCard();
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFE7F2FC), borderRadius: BorderRadius.circular(16)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.lightbulb_outline_rounded, color: _blue), SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Dica de organização', style: TextStyle(fontWeight: FontWeight.w800, color: _navy)), SizedBox(height: 4), Text('Separe um tempo para planejar, priorize tarefas urgentes e registre depois o que funcionou na aula.', style: TextStyle(fontSize: 12, color: _navy, height: 1.35))]))]));
}

class DatabaseRepository extends RepositoryBase {
  Future<List<Map<String, Object?>>> allPlanning() async {
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    return (await db).query('planning', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'date ASC, id DESC');
  }
  Future<int> savePlanning(String title, String content) async {
    final professorId = await currentProfessorId;
    if (professorId == null) throw StateError('Faça login para salvar o planejamento.');
    return (await db).insert('planning', {'professor_id': professorId, 'title': title, 'content': content, 'date': DateTime.now().toIso8601String()});
  }
}
