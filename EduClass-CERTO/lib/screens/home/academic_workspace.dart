import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/database/database_helper.dart';

/// Áreas acadêmicas ligadas diretamente ao banco local do EduClass.
class AcademicWorkspace extends StatefulWidget {
  final AcademicMode mode;
  const AcademicWorkspace({super.key, required this.mode});
  @override State<AcademicWorkspace> createState() => _AcademicWorkspaceState();
}
enum AcademicMode { students, attendance, assessments, reports }

class _AcademicWorkspaceState extends State<AcademicWorkspace> {
  final dbHelper = DatabaseHelper.instance;
  List<Map<String,Object?>> classrooms = [], students = [], assessments = [], sessions = [], reportRows = [];
  int? classroomId, assessmentId;
  bool loading = true;
  String selectedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final statuses = <int,String>{};
  final gradeControllers = <int,TextEditingController>{};
  @override void initState(){super.initState();load();}
  @override void dispose(){for(final c in gradeControllers.values){c.dispose();}super.dispose();}
  String get heading => switch(widget.mode){AcademicMode.students=>'Alunos',AcademicMode.attendance=>'Chamada',AcademicMode.assessments=>'Avaliações e notas',AcademicMode.reports=>'Relatórios'};
  IconData get headingIcon => switch(widget.mode){AcademicMode.students=>Icons.groups_2_rounded,AcademicMode.attendance=>Icons.fact_check_rounded,AcademicMode.assessments=>Icons.school_rounded,AcademicMode.reports=>Icons.query_stats_rounded};
  Future<void> load() async {
    // Em atualizações posteriores, mantém a lista visível enquanto consulta o SQLite.
    // O indicador de carregamento aparece apenas na primeira abertura da tela.
    final db=await dbHelper.database;
    // Cada conta só pode visualizar turmas vinculadas às próprias escolas.
    final professorId=(await SharedPreferences.getInstance()).getInt('user_id');
    if (professorId == null) {
      classrooms=[];
      classroomId=null;
      students=[]; assessments=[]; sessions=[]; reportRows=[];
      if(mounted) setState(()=>loading=false);
      return;
    }
    classrooms=await db.rawQuery(
      'SELECT c.*, s.name AS school_name FROM classrooms c '
      'JOIN schools s ON s.id=c.school_id WHERE s.professor_id=? '
      'ORDER BY s.name,c.name',
      [professorId],
    );
    if(classroomId==null || !classrooms.any((c)=>c['id']==classroomId)){classroomId=classrooms.isEmpty?null:classrooms.first['id'] as int?;}
    students=[];assessments=[];sessions=[];reportRows=[];
    if(classroomId!=null){
      students=await db.query('students',where:'classroom_id=? AND active=1',whereArgs:[classroomId],orderBy:'name');
      assessments=await db.query('assessments',where:'classroom_id=?',whereArgs:[classroomId],orderBy:'date DESC');
      sessions=await db.rawQuery('''SELECT ss.*, COUNT(ar.id) marked, SUM(CASE WHEN ar.status='present' THEN 1 ELSE 0 END) present_count, SUM(CASE WHEN ar.status='absent' THEN 1 ELSE 0 END) absent_count, SUM(CASE WHEN ar.status='justified' THEN 1 ELSE 0 END) justified_count FROM attendance_sessions ss LEFT JOIN attendance_records ar ON ar.session_id=ss.id WHERE ss.classroom_id=? GROUP BY ss.id ORDER BY ss.date DESC''',[classroomId]);
      reportRows=await db.rawQuery('''SELECT s.id,s.name, (SELECT COUNT(*) FROM grades g JOIN assessments ax ON ax.id=g.assessment_id WHERE g.student_id=s.id AND ax.classroom_id=s.classroom_id) grade_count, (SELECT AVG(g.value) FROM grades g JOIN assessments ax ON ax.id=g.assessment_id WHERE g.student_id=s.id AND ax.classroom_id=s.classroom_id) average, (SELECT COUNT(*) FROM attendances a WHERE a.student_id=s.id AND a.status='present') present_count, (SELECT COUNT(*) FROM attendances a WHERE a.student_id=s.id AND a.status IN ('absent','justified')) absent_count, (SELECT COUNT(*) FROM attendances a WHERE a.student_id=s.id) attendance_count FROM students s WHERE s.classroom_id=? AND s.active=1 ORDER BY s.name''',[classroomId]);
      if(assessmentId==null || !assessments.any((a)=>a['id']==assessmentId)) assessmentId=assessments.isEmpty?null:assessments.first['id'] as int?;
    }
    if(mounted)setState(()=>loading=false);
  }
  Future<void> chooseClass(int? id) async {classroomId=id;assessmentId=null;statuses.clear();await load();}
  Future<void> addStudent([Map<String,Object?>? old]) async {
    if (classroomId == null) { _message('Cadastre e selecione uma turma antes de adicionar alunos.'); return; }
    final name = TextEditingController(text: old?['name']?.toString() ?? '');
    final email = TextEditingController(text: old?['email']?.toString() ?? '');
    var saving = false;
    try {
      final ok = await showDialog<bool>(context: context, barrierDismissible: false, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text(old == null ? 'Cadastrar aluno' : 'Editar aluno'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nome completo *')),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-mail (opcional)')),
        ]),
        actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: saving ? null : () async {
            final studentName = name.text.trim();
            if (studentName.isEmpty) { _message('Informe o nome do aluno.'); return; }
            setD(() => saving = true);
            try {
              final db = await dbHelper.database;
              await db.transaction((txn) async {
                final professorId=(await SharedPreferences.getInstance()).getInt('user_id');
                if (professorId == null) throw StateError('Sua sessão expirou. Entre novamente.');
                final classes = await txn.rawQuery(
                  'SELECT c.id FROM classrooms c JOIN schools s ON s.id=c.school_id '
                  'WHERE c.id=? AND s.professor_id=? LIMIT 1',
                  [classroomId, professorId],
                );
                if (classes.isEmpty) throw StateError('A turma não pertence à conta atual. Atualize a tela e tente novamente.');
                final values = <String,Object?>{'name': studentName, 'email': email.text.trim(), 'classroom_id': classroomId, 'active': 1};
                if (old == null) {
                  values['created_at'] = DateTime.now().toIso8601String();
                  await txn.insert('students', values);
                } else {
                  final changed = await txn.update('students', values, where: 'id=? AND classroom_id=?', whereArgs: [old['id'], classroomId]);
                  if (changed == 0) throw StateError('O aluno não foi encontrado nesta turma.');
                }
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            } catch (e) {
              setD(() => saving = false);
              _message('Não foi possível salvar o aluno: $e');
            }
          }, child: saving ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Salvar'))],
      )));
      if (ok == true && mounted) { await load(); _message(old == null ? 'Aluno cadastrado com sucesso.' : 'Aluno atualizado com sucesso.'); }
    } catch (e) { _message('Erro ao abrir cadastro: $e'); }
    finally { name.dispose(); email.dispose(); }
  }
  Future<void> importStudents() async {
    final input=TextEditingController(); final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Importar lista de alunos'),content:SizedBox(width:480,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Cole nomes separados por linha. Também aceita CSV simples: nome,email.'),const SizedBox(height:10),TextField(controller:input,minLines:5,maxLines:10,decoration:const InputDecoration(hintText:'Ana Silva\nJoão Souza,joao@email.com'))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Importar'))]));
    if(ok==true&&classroomId!=null){final db=await dbHelper.database;int added=0;for(final line in input.text.split(RegExp(r'\r?\n'))){final parts=line.split(',');final name=parts.first.trim().replaceAll('"','');if(name.isEmpty||name.toLowerCase()=='nome')continue;await db.insert('students',{'classroom_id':classroomId,'name':name,'email':parts.length>1?parts[1].trim().replaceAll('"',''):'','active':1,'created_at':DateTime.now().toIso8601String()});added++;}if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$added aluno(s) importado(s).')));}
    input.dispose();if(ok==true)await load();
  }
  Future<void> exportStudents() async {final csv='nome,email,escola,turma,disciplina,horario\n'+students.map((s){final c=classrooms.firstWhere((x)=>x['id']==classroomId);String q(Object? x)=>'"${(x??'').toString().replaceAll('"','""')}"';return [q(s['name']),q(s['email']),q(c['school_name']),q(c['name']),q(c['subject']),q('${c['start_time']??''}-${c['end_time']??''}')].join(',');}).join('\n');await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('CSV pronto para exportar'),content:SizedBox(width:520,child:SelectableText(csv)),actions:[TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:csv)),icon:const Icon(Icons.copy),label:const Text('Copiar CSV')),FilledButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Fechar'))]));}
  Future<void> markAttendance() async {
    if(students.isEmpty){_message('Cadastre alunos antes de fazer a chamada.');return;}
    final db=await dbHelper.database;final found=await db.query('attendance_sessions',where:'classroom_id=? AND date=? AND subject=?',whereArgs:[classroomId,selectedDate,''],limit:1);final old=<int,String>{};
    if(found.isNotEmpty){final rows=await db.query('attendance_records',where:'session_id=?',whereArgs:[found.first['id']]);for(final r in rows){old[r['student_id'] as int]=r['status'] as String;}}
    statuses..clear()..addAll({for(final s in students)(s['id'] as int):(old[s['id']]??'present')});
    if(!mounted)return;await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(title:Text('Chamada • $selectedDate'),content:SizedBox(width:520,height:460,child:ListView(children:students.map((s){final id=s['id'] as int;return ListTile(title:Text(s['name'].toString()),subtitle:DropdownButton<String>(value:statuses[id]??'present',isExpanded:true,items:const [DropdownMenuItem(value:'present',child:Text('Presente')),DropdownMenuItem(value:'absent',child:Text('Falta')),DropdownMenuItem(value:'justified',child:Text('Falta justificada'))],onChanged:(v)=>setD(()=>statuses[id]=v??'present')),leading:const Icon(Icons.person_outline));}).toList())),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),FilledButton.icon(onPressed:()async{await db.transaction((txn)async{int sid;if(found.isEmpty){sid=await txn.insert('attendance_sessions',{'classroom_id':classroomId,'date':selectedDate,'subject':'','created_at':DateTime.now().toIso8601String()});}else{sid=found.first['id'] as int;}for(final e in statuses.entries){final existing=await txn.query('attendance_records',where:'session_id=? AND student_id=?',whereArgs:[sid,e.key],limit:1);final vals={'session_id':sid,'student_id':e.key,'status':e.value,'note':''};if(existing.isEmpty){await txn.insert('attendance_records',vals);}else{await txn.update('attendance_records',vals,where:'id=?',whereArgs:[existing.first['id']]);}final oldA=await txn.query('attendances',where:'student_id=? AND date=?',whereArgs:[e.key,selectedDate],limit:1);final av={'student_id':e.key,'date':selectedDate,'present':e.value=='present'?1:0,'status':e.value,'classroom_id':classroomId,'subject':''};if(oldA.isEmpty){await txn.insert('attendances',av);}else{await txn.update('attendances',av,where:'id=?',whereArgs:[oldA.first['id']]);}}});if(ctx.mounted)Navigator.pop(ctx);},icon:const Icon(Icons.save),label:const Text('Salvar chamada'))])));await load();
  }
  Future<void> addAssessment() async {
    if (classroomId == null) { _message('Selecione uma turma antes de cadastrar a avaliação.'); return; }
    final title = TextEditingController();
    final date = TextEditingController(text: selectedDate);
    final value = TextEditingController(text: '10');
    final selectedClass = classrooms.firstWhere((c) => c['id'] == classroomId);
    final subject = TextEditingController(text: selectedClass['subject']?.toString() ?? '');
    final desc = TextEditingController(); final criteria = TextEditingController();
    String type = 'prova'; var saving = false;
    try {
      final saved = await showDialog<bool>(context: context, barrierDismissible: false, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: const Text('Nova avaliação'),
        content: SizedBox(width: 500, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Título *')),
          TextField(controller: date, decoration: const InputDecoration(labelText: 'Data (AAAA-MM-DD)')),
          DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'Tipo'), items: const [DropdownMenuItem(value:'prova',child:Text('Prova')),DropdownMenuItem(value:'trabalho',child:Text('Trabalho')),DropdownMenuItem(value:'atividade',child:Text('Atividade'))], onChanged: saving ? null : (v) => setD(() => type = v ?? 'prova')),
          TextField(controller: value, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: const InputDecoration(labelText:'Valor máximo')),
          TextField(controller: subject, decoration: const InputDecoration(labelText:'Disciplina')),
          TextField(controller: desc, decoration: const InputDecoration(labelText:'Descrição')),
          TextField(controller: criteria, decoration: const InputDecoration(labelText:'Critérios')),
        ]))),
        actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: saving ? null : () async {
            final max = double.tryParse(value.text.trim().replaceAll(',','.'));
            final parsedDate = DateTime.tryParse(date.text.trim());
            if (title.text.trim().isEmpty || parsedDate == null || max == null || max <= 0) { _message('Confira título, data e valor máximo.'); return; }
            setD(() => saving = true);
            try {
              final db = await dbHelper.database;
              await db.transaction((txn) async {
                final aid = await txn.insert('assessments', {'classroom_id':classroomId,'title':title.text.trim(),'date':date.text.trim(),'description':desc.text.trim(),'criteria':criteria.text.trim(),'max_value':max,'assessment_type':type,'subject':subject.text.trim(),'period':'','notes':''});
                final owner = await txn.rawQuery('SELECT s.professor_id FROM classrooms c JOIN schools s ON s.id=c.school_id WHERE c.id=? LIMIT 1', [classroomId]);
                await txn.insert('calendar_events', {'professor_id':owner.isEmpty ? null : owner.first['professor_id'],'title':title.text.trim(),'date':date.text.trim(),'type':'Avaliação','description':desc.text.trim(),'classroom_id':classroomId,'subject':subject.text.trim(),'assessment_id':aid,'completed':0});
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            } catch (e) { setD(() => saving = false); _message('Não foi possível salvar a avaliação: $e'); }
          }, child: saving ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Salvar avaliação'))],
      )));
      if (saved == true && mounted) { await load(); _message('Avaliação salva e adicionada ao calendário.'); }
    } catch (e) { _message('Erro ao cadastrar avaliação: $e'); }
    finally { for (final c in [title,date,value,subject,desc,criteria]) { c.dispose(); } }
  }

  Future<void> launchGrades(Map<String,Object?> assessment) async {
    if (students.isEmpty) { _message('Cadastre alunos nesta turma antes de lançar notas.'); return; }
    final db = await dbHelper.database;
    final rows = await db.query('grades', where:'assessment_id=?', whereArgs:[assessment['id']]);
    final saved = {for (final r in rows) r['student_id'] as int: (r['value'] as num).toDouble()};
    for (final c in gradeControllers.values) { c.dispose(); }
    gradeControllers.clear();
    for (final student in students) { final id = student['id'] as int; gradeControllers[id] = TextEditingController(text:saved[id]?.toString() ?? ''); }
    var saving = false;
    if (!mounted) return;
    try {
      final done = await showDialog<bool>(context:context, barrierDismissible:false, builder:(ctx)=>StatefulBuilder(builder:(ctx,setD)=>AlertDialog(
        title:Text('Notas • ${assessment['title']}'),
        content:SizedBox(width:500,height:460,child:ListView(children:students.map((student){final id=student['id'] as int;return Padding(padding:const EdgeInsets.only(bottom:8),child:TextField(controller:gradeControllers[id],enabled:!saving,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:student['name'].toString(),suffixText:'/ ${assessment['max_value']}')));}).toList())),
        actions:[TextButton(onPressed:saving?null:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
          FilledButton(onPressed:saving?null:()async{
            final max=(assessment['max_value'] as num).toDouble();
            final parsed=<int,double>{};
            for(final student in students){final id=student['id'] as int;final raw=gradeControllers[id]!.text.trim();if(raw.isEmpty)continue;final grade=double.tryParse(raw.replaceAll(',','.'));if(grade==null||grade<0||grade>max){_message('A nota de ${student['name']} deve ficar entre 0 e $max.');return;}parsed[id]=grade;}
            setD(()=>saving=true);
            try {
              await db.transaction((txn)async{
                final valid=await txn.query('assessments',columns:['id'],where:'id=? AND classroom_id=?',whereArgs:[assessment['id'],classroomId],limit:1);
                if(valid.isEmpty)throw StateError('A avaliação não pertence à turma selecionada.');
                for(final student in students){final id=student['id'] as int;final grade=parsed[id];final existing=await txn.query('grades',columns:['id'],where:'assessment_id=? AND student_id=?',whereArgs:[assessment['id'],id],limit:1);
                  if(grade==null){if(existing.isNotEmpty)await txn.delete('grades',where:'id=?',whereArgs:[existing.first['id']]);}
                  else if(existing.isEmpty){await txn.insert('grades',{'assessment_id':assessment['id'],'student_id':id,'value':grade});}
                  else{await txn.update('grades',{'value':grade},where:'id=?',whereArgs:[existing.first['id']]);}
                }
              });
              if(ctx.mounted)Navigator.pop(ctx,true);
            }catch(e){setD(()=>saving=false);_message('Não foi possível salvar as notas: $e');}
          },child:saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Text('Salvar notas'))]
      )));
      if(done==true&&mounted){await load();_message('Notas salvas com sucesso.');}
    }catch(e){_message('Erro ao lançar notas: $e');}
    finally{for(final c in gradeControllers.values){c.dispose();}gradeControllers.clear();}
  }
  void _message(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}
  @override Widget build(BuildContext context){final theme=Theme.of(context);return Scaffold(backgroundColor:theme.scaffoldBackgroundColor,body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(24),children:[
    Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF102A43),Color(0xFF176B87),Color(0xFF247BA0)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(24)),child:Row(children:[Container(width:54,height:54,decoration:BoxDecoration(color:Colors.white.withOpacity(.14),borderRadius:BorderRadius.circular(17)),child:Icon(headingIcon,color:const Color(0xFF9AF2E0),size:29)),const SizedBox(width:16),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('EDUCLASS • CENTRAL ACADÊMICA',style:TextStyle(color:Colors.cyan.shade100,fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.5)),const SizedBox(height:6),Text(heading,style:const TextStyle(color:Colors.white,fontSize:27,fontWeight:FontWeight.w900)),const SizedBox(height:4),Text('Registros reais, relacionados à turma e salvos no banco local.',style:TextStyle(color:Colors.white.withOpacity(.8),fontSize:12))]),)])),
    const SizedBox(height:20),if(loading)const Center(child:Padding(padding:EdgeInsets.all(40),child:CircularProgressIndicator()))else ...[
      if(classrooms.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[const Icon(Icons.domain_disabled_outlined,size:42),const SizedBox(height:8),const Text('Nenhuma turma cadastrada',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),const SizedBox(height:6),const Text('Cadastre uma escola e uma turma em “Escolas e turmas” para começar.'),]))),
      if(classrooms.isNotEmpty)...[
        DropdownButtonFormField<int>(value:classroomId,decoration:const InputDecoration(labelText:'Escola e turma',prefixIcon:Icon(Icons.apartment_rounded),filled:true),items:classrooms.map((c)=>DropdownMenuItem<int>(value:c['id'] as int,child:Text('${c['school_name']} • ${c['name']}'))).toList(),onChanged:chooseClass),
        const SizedBox(height:18),
        if(widget.mode==AcademicMode.students)...[_stats(students.length,'alunos ativos',Icons.groups_rounded),const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[FilledButton.icon(onPressed:()=>addStudent(),icon:const Icon(Icons.person_add_alt_1),label:const Text('Cadastrar aluno')),OutlinedButton.icon(onPressed:importStudents,icon:const Icon(Icons.playlist_add),label:const Text('Importar lista')),OutlinedButton.icon(onPressed:exportStudents,icon:const Icon(Icons.file_download_outlined),label:const Text('Exportar CSV'))]),const SizedBox(height:12),if(students.isEmpty)const _Empty(message:'Ainda não há alunos nesta turma.')else ...students.map((s)=>Card(child:ListTile(leading:CircleAvatar(child:Text(s['name'].toString().isEmpty?'?':s['name'].toString()[0].toUpperCase())),title:Text(s['name'].toString()),subtitle:Text((s['email']??'Sem e-mail').toString()),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='edit')await addStudent(s);if(v=='delete'){final db=await dbHelper.database;await db.update('students',{'active':0},where:'id=?',whereArgs:[s['id']]);await load();}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Editar')),PopupMenuItem(value:'delete',child:Text('Inativar'))]))))],
        if(widget.mode==AcademicMode.attendance)...[_stats(students.length,'alunos na chamada',Icons.fact_check_rounded),const SizedBox(height:12),Row(children:[Expanded(child:Text('Data da chamada',style:theme.textTheme.titleMedium)),OutlinedButton.icon(onPressed:()async{final d=await showDatePicker(context:context,initialDate:DateTime.tryParse(selectedDate)??DateTime.now(),firstDate:DateTime(2000),lastDate:DateTime(2100));if(d!=null)setState(()=>selectedDate=DateFormat('yyyy-MM-dd').format(d));},icon:const Icon(Icons.calendar_month),label:Text(selectedDate))]),const SizedBox(height:8),FilledButton.icon(onPressed:markAttendance,icon:const Icon(Icons.fact_check),label:const Text('Fazer / editar chamada')),const SizedBox(height:18),Text('Histórico de chamadas',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),if(sessions.isEmpty)const _Empty(message:'As chamadas salvas aparecerão aqui.')else ...sessions.map((s)=>Card(child:ListTile(leading:const Icon(Icons.history_rounded),title:Text(s['date'].toString()),subtitle:Text('Presentes: ${s['present_count']??0} • Faltas: ${s['absent_count']??0} • Justificadas: ${s['justified_count']??0}'),trailing:Text('${s['marked']??0}/${students.length}'))))],
        if(widget.mode==AcademicMode.assessments)...[_stats(assessments.length,'avaliações cadastradas',Icons.assignment_rounded),const SizedBox(height:12),FilledButton.icon(onPressed:addAssessment,icon:const Icon(Icons.add),label:const Text('Nova prova ou trabalho')),const SizedBox(height:12),if(assessments.isEmpty)const _Empty(message:'Cadastre uma avaliação para lançar notas e alimentar os relatórios.')else ...assessments.map((a)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Icon(Icons.event_note_rounded,color:Color(0xFF247BA0)),const SizedBox(width:10),Expanded(child:Text(a['title'].toString(),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))),Text('${a['max_value']} pts')]),const SizedBox(height:5),Text('${a['assessment_type']} • ${a['date']} • ${a['subject']??''}'),if((a['description']??'').toString().isNotEmpty)Text(a['description'].toString()),const SizedBox(height:10),Align(alignment:Alignment.centerRight,child:FilledButton.tonalIcon(onPressed:()=>launchGrades(a),icon:const Icon(Icons.edit_note_rounded),label:const Text('Lançar / consultar notas')))]))))],
        if (widget.mode == AcademicMode.reports) ...[
          _stats(students.length, 'alunos considerados', Icons.groups_rounded),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, Object?>>>(
            future: dbHelper.database.then((db) => db.rawQuery(
              'SELECT COUNT(*) AS n, AVG(g.value) AS avg FROM grades g JOIN students s ON s.id=g.student_id JOIN assessments a ON a.id=g.assessment_id WHERE s.classroom_id=?',
              [classroomId],
            )),
            builder: (ctx, snap) {
              final row = snap.data?.first;
              final count = (row?['n'] as num?)?.toInt() ?? 0;
              final average = (row?['avg'] as num?)?.toDouble() ?? 0;
              return Row(children: [
                Expanded(child: _stats(count, 'notas lançadas', Icons.grade_rounded)),
                const SizedBox(width: 10),
                Expanded(child: _stats(average.toStringAsFixed(1), 'média geral', Icons.query_stats_rounded)),
              ]);
            },
          ),
          const SizedBox(height: 16),
          Text('Desempenho individual', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (reportRows.isEmpty)
            const _Empty(message: 'Cadastre alunos, chamadas e notas para gerar relatórios reais.')
          else
            ...reportRows.map((row) {
              final average = (row['average'] as num?)?.toDouble();
              final total = (row['attendance_count'] as num?)?.toInt() ?? 0;
              final present = (row['present_count'] as num?)?.toInt() ?? 0;
              final frequency = total == 0 ? 0.0 : present * 100 / total;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        children: [
                          _metric('Média', average?.toStringAsFixed(1) ?? '—'),
                          _metric('Notas', '${row['grade_count'] ?? 0}'),
                          _metric('Frequência', total == 0 ? '—' : '${frequency.toStringAsFixed(1)}%'),
                          _metric('Faltas', '${row['absent_count'] ?? 0}'),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ]
    ]])));}
  Widget _stats(Object value,String label,IconData icon)=>Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Theme.of(context).cardColor,borderRadius:BorderRadius.circular(17),border:Border.all(color:Theme.of(context).dividerColor.withOpacity(.35))),child:Row(children:[Icon(icon,color:const Color(0xFF247BA0),size:25),const SizedBox(width:12),Text('$value',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:23)),const SizedBox(width:9),Expanded(child:Text(label,style:Theme.of(context).textTheme.bodyMedium))]));
  Widget _metric(String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:Theme.of(context).textTheme.bodySmall),Text(value,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))]);
}
class _Empty extends StatelessWidget{final String message;const _Empty({required this.message});@override Widget build(BuildContext context)=>Container(width:double.infinity,padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:Theme.of(context).cardColor,borderRadius:BorderRadius.circular(18)),child:Column(children:[const Icon(Icons.inbox_outlined,size:38),const SizedBox(height:8),Text(message,textAlign:TextAlign.center)]));}
