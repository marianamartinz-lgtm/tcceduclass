import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final repo = CalendarRepository();
  List<CalendarEvent> events = [];
  DateTime selected = DateTime.now(), focused = DateTime.now();
  bool loading = true;

  // Feriados nacionais e pontos facultativos federais de 2026.
  // Inclui 9 de julho como feriado estadual de São Paulo.
  static const holidays2026 = <String, String>{
    '2026-01-01': 'Confraternização Universal',
    '2026-02-16': 'Carnaval • ponto facultativo',
    '2026-02-17': 'Carnaval • ponto facultativo',
    '2026-02-18': 'Quarta-feira de Cinzas • até 14h',
    '2026-04-03': 'Paixão de Cristo',
    '2026-04-20': 'Emenda • ponto facultativo',
    '2026-04-21': 'Tiradentes',
    '2026-05-01': 'Dia Mundial do Trabalho',
    '2026-06-04': 'Corpus Christi • ponto facultativo',
    '2026-06-05': 'Emenda • ponto facultativo',
    '2026-07-09': 'Revolução Constitucionalista • SP',
    '2026-09-07': 'Independência do Brasil',
    '2026-10-12': 'Nossa Senhora Aparecida',
    '2026-10-28': 'Servidor Público federal • ponto facultativo',
    '2026-11-02': 'Finados',
    '2026-11-15': 'Proclamação da República',
    '2026-11-20': 'Consciência Negra',
    '2026-12-24': 'Véspera de Natal • após 13h',
    '2026-12-25': 'Natal',
    '2026-12-31': 'Véspera de Ano Novo • após 13h',
  };

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try { events = await repo.all(); } catch (_) { events = []; }
    if (mounted) setState(() => loading = false);
  }

  List<CalendarEvent> get dayEvents => events
      .where((e) => e.date.startsWith(DateFormat('yyyy-MM-dd').format(selected)))
      .toList();

  Future<void> add() async {
    final result = await showDialog<CalendarEvent>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CalendarEventDialog(),
    );
    if (result == null || !mounted) return;
    try {
      await repo.save(result);
      if (!mounted) return;
      final date = DateTime.parse(result.date);
      setState(() {
        selected = date;
        focused = DateTime(date.year, date.month);
      });
      await load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tarefa salva no calendário.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar a tarefa: $error')),
        );
      }
    }
  }

  Future<void> toggle(CalendarEvent e) async {
    try {
      await repo.save(CalendarEvent(id: e.id, title: e.title, date: e.date, type: e.type, description: e.description, time: e.time, school: e.school, completed: !e.completed));
      await load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível atualizar a tarefa: $error')));
    }
  }
  Future<void> remove(CalendarEvent e) async {
    try { if (e.id != null) await repo.delete(e.id!); await load(); }
    catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível excluir a tarefa: $error'))); }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthHolidays = holidays2026.entries.where((e) { final d = DateTime.parse(e.key); return d.year == focused.year && d.month == focused.month; }).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(onPressed: add, icon: const Icon(Icons.add), label: const Text('Nova tarefa')),
      body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(22,22,22,100), children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFE4EEFC), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.calendar_month_rounded, color: Color(0xFF2166B2), size: 27)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Calendário e tarefas', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)), Text(DateFormat("EEEE, d 'de' MMMM 'de' yyyy", 'pt_BR').format(DateTime.now()), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))])),
          IconButton(tooltip: 'Ir para hoje', onPressed: () => setState(() { selected = DateTime.now(); focused = DateTime.now(); }), icon: const Icon(Icons.today_outlined)),
        ]),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: theme.dividerColor.withOpacity(.25)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Mês anterior',
                        onPressed: () => setState(() => focused = DateTime(focused.year, focused.month - 1)),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          DateFormat('MMMM yyyy', 'pt_BR').format(focused),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Próximo mês',
                        onPressed: () => setState(() => focused = DateTime(focused.year, focused.month + 1)),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (final d in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text(
                                d,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  _MonthGrid(
                    month: focused,
                    selected: selected,
                    events: events,
                    holidays: holidays2026,
                    onSelect: (d) => setState(() => selected = d),
                  ),
                  const SizedBox(height: 8),
                  const Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(color: Color(0xFF2166B2), text: 'Selecionado'),
                      _LegendDot(color: Color(0xFFEA9D38), text: 'Feriado / emenda'),
                      _LegendDot(color: Color(0xFF21A6A1), text: 'Tarefa'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD3E3FC))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.flag_outlined, color: Color(0xFF2166B2)), SizedBox(width: 8), Text('Feriados e emendas • 2026', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF174B91)))]),
          const SizedBox(height: 5),
          const Text('Datas nacionais e pontos facultativos federais. Feriados locais podem variar por estado e município.', style: TextStyle(fontSize: 12, color: Color(0xFF496581))),
          const SizedBox(height: 7),
          if (monthHolidays.isEmpty) const Text('Nenhuma data cadastrada para este mês.'),
          ...monthHolidays.map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFFEA9D38), shape: BoxShape.circle)), const SizedBox(width: 8), SizedBox(width: 30, child: Text(e.key.substring(8), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF174B91)))), Expanded(child: Text(e.value, style: const TextStyle(fontSize: 12, color: Color(0xFF344C68))))]))),
        ])),
        const SizedBox(height: 22),
        Row(children: [Expanded(child: Text(DateFormat("d 'de' MMMM",'pt_BR').format(selected), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFE4EEFC), borderRadius: BorderRadius.circular(30)), child: Text('${dayEvents.length} compromisso(s)', style: const TextStyle(color: Color(0xFF2166B2), fontWeight: FontWeight.w700)))]),
        const SizedBox(height: 12),
        if (dayEvents.isEmpty) Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: theme.dividerColor.withOpacity(.25))), child: const Column(children: [Icon(Icons.event_available_outlined, size: 36, color: Color(0xFF21A6A1)), SizedBox(height: 8), Text('Dia livre por enquanto', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), SizedBox(height: 4), Text('Adicione uma aula, prazo ou lembrete para se organizar.')])),
        ...dayEvents.map((e) => Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: theme.dividerColor.withOpacity(.25))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Checkbox(value: e.completed, onChanged: (_) => toggle(e)), Container(width: 4, height: 72, decoration: BoxDecoration(color: _color(e.type), borderRadius: BorderRadius.circular(5))), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, decoration: e.completed ? TextDecoration.lineThrough : null)), const SizedBox(height: 4), Wrap(spacing: 10, runSpacing: 4, children: [_tag(Icons.schedule, e.time.isEmpty ? 'Horário não definido' : e.time), _tag(Icons.sell_outlined, e.type)]), if (e.school.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: _tag(Icons.school_outlined, e.school)), if (e.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(e.description, style: theme.textTheme.bodyMedium))])),
          IconButton(onPressed: () => remove(e), icon: const Icon(Icons.delete_outline), tooltip: 'Excluir'),
        ]))),
      ])),
    );
  }

  Widget _tag(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: Colors.blueGrey), const SizedBox(width: 4), Text(text, style: const TextStyle(fontSize: 12))]);
  Color _color(String type) => switch (type) { 'Aula' => const Color(0xFF21A6A1), 'Avaliação' => const Color(0xFFCB7A25), 'Reunião' => const Color(0xFF5867B7), 'Prazo' => const Color(0xFFCA5262), _ => const Color(0xFF4F91CA) };
}

class _LegendDot extends StatelessWidget {
  final Color color; final String text;
  const _LegendDot({required this.color, required this.text});
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 5), Text(text, style: const TextStyle(fontSize: 11))]);
}

class _MonthGrid extends StatelessWidget {
  final DateTime month, selected;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onSelect;
  final Map<String, String> holidays;
  const _MonthGrid({required this.month, required this.selected, required this.events, required this.onSelect, required this.holidays});
  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final offset = first.weekday % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 3, crossAxisSpacing: 3, childAspectRatio: 1.25), itemCount: offset + days, itemBuilder: (context, i) {
      if (i < offset) return const SizedBox();
      final day = i - offset + 1;
      final date = DateTime(month.year, month.month, day);
      final key = DateFormat('yyyy-MM-dd').format(date);
      final isSelected = date.year == selected.year && date.month == selected.month && date.day == selected.day;
      final today = date.year == DateTime.now().year && date.month == DateTime.now().month && date.day == DateTime.now().day;
      final hasEvent = events.any((e) => e.date.startsWith(key));
      final holiday = holidays.containsKey(key);
      return InkWell(borderRadius: BorderRadius.circular(10), onTap: () => onSelect(date), child: Container(decoration: BoxDecoration(color: isSelected ? const Color(0xFF2166B2) : (holiday ? const Color(0xFFFFF1D8) : null), borderRadius: BorderRadius.circular(10), border: today && !isSelected ? Border.all(color: const Color(0xFF21A6A1), width: 1.5) : null), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('$day', style: TextStyle(fontWeight: isSelected || today || holiday ? FontWeight.w800 : FontWeight.normal, fontSize: 12, color: isSelected ? Colors.white : (holiday ? const Color(0xFF9B6117) : null))), const SizedBox(height: 2), Container(width: 5, height: 5, decoration: BoxDecoration(color: holiday ? (isSelected ? Colors.white : const Color(0xFFEA9D38)) : (hasEvent ? (isSelected ? Colors.white : const Color(0xFF21A6A1)) : Colors.transparent), shape: BoxShape.circle))])));
    });
  }
}


class _CalendarEventDialog extends StatefulWidget {
  const _CalendarEventDialog();

  @override
  State<_CalendarEventDialog> createState() => _CalendarEventDialogState();
}

class _CalendarEventDialogState extends State<_CalendarEventDialog> {
  final title = TextEditingController();
  final school = TextEditingController();
  final details = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String type = 'Aula';
  String time = '08:00';
  DateTime date = DateTime.now();

  @override
  void dispose() {
    title.dispose();
    school.dispose();
    details.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> chooseTime() async {
    final parts = time.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked != null && mounted) {
      setState(() {
        time = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  void submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(CalendarEvent(
      title: title.text.trim(),
      date: DateFormat('yyyy-MM-dd').format(date),
      type: type,
      description: details.text.trim(),
      time: time,
      school: school.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova tarefa', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Título *', prefixIcon: Icon(Icons.edit_note)),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Informe um título.' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Tipo', prefixIcon: Icon(Icons.category_outlined)),
                  items: const ['Aula', 'Planejamento', 'Reunião', 'Avaliação', 'Prazo', 'Evento', 'Pessoal']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => setState(() => type = v ?? type),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: OutlinedButton.icon(
                      onPressed: chooseDate,
                      icon: const Icon(Icons.calendar_month),
                      label: Text(DateFormat('dd/MM/yyyy').format(date)),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(
                      onPressed: chooseTime,
                      icon: const Icon(Icons.schedule),
                      label: Text(time),
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: school,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Escola / turma', prefixIcon: Icon(Icons.school_outlined)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: details,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Detalhes e pendências', alignLabelWithHint: true, prefixIcon: Icon(Icons.notes)),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton.icon(onPressed: submit, icon: const Icon(Icons.check), label: const Text('Salvar tarefa')),
      ],
    );
  }
}
