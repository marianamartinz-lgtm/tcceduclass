import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/repository_base.dart';

class DataScreen extends StatefulWidget{const DataScreen({super.key});@override State<DataScreen> createState()=>_DataScreenState();}
class _DataScreenState extends State<DataScreen>{final repo=_DataRepository();String selected='calendar_events';bool loading=true;List<Map<String,Object?>> rows=[];final tables=const {'calendar_events':'Calendário e tarefas','wellness_checkins':'Registros de bem-estar','planning':'Planejamentos e ideias','schools':'Escolas','classrooms':'Turmas','students':'Estudantes','favorites':'Favoritos','history':'Histórico','professors':'Perfil da conta'};
 @override void initState(){super.initState();load();}Future<void>load()async{setState(()=>loading=true);try{rows=await repo.readTable(selected);}catch(e){rows=[];}if(mounted)setState(()=>loading=false);}
 String pretty(Object? v){if(v==null)return '—';if(v is String&&v.contains('T')){try{return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(v));}catch(_){}}return v.toString();}
 @override Widget build(BuildContext c){final theme=Theme.of(c);return Scaffold(body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.fromLTRB(22,22,22,36),children:[Row(children:[Container(width:52,height:52,decoration:BoxDecoration(color:const Color(0xFFE7EFFD),borderRadius:BorderRadius.circular(17)),child:const Icon(Icons.storage_rounded,color:Color(0xFF3567B3),size:28)),const SizedBox(width:13),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Dados salvos',style:theme.textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w900)),const Text('Consulte as informações gravadas no EduClass.')]))]),const SizedBox(height:12),Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFE9F5F2),borderRadius:BorderRadius.circular(16)),child:const Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.info_outline,color:Color(0xFF2166B2)),SizedBox(width:9),Expanded(child:Text('No navegador, os dados ficam no armazenamento local do navegador (SQLite via WASM/IndexedDB), no mesmo endereço usado para abrir o app. Esta tela mostra os registros que o EduClass consegue consultar.',style:TextStyle(color:Color(0xFF285D55),height:1.4)))])),const SizedBox(height:18),DropdownButtonFormField<String>(value:selected,decoration:const InputDecoration(labelText:'Escolha o conjunto de dados',prefixIcon:Icon(Icons.table_chart_outlined)),items:tables.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v!=null)setState(()=>selected=v);load();}),const SizedBox(height:16),Row(children:[Expanded(child:Text(tables[selected]??selected,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),Text('${rows.length} registro(s)',style:theme.textTheme.bodySmall)]),const SizedBox(height:10),if(loading)const Padding(padding:EdgeInsets.all(30),child:Center(child:CircularProgressIndicator()))else if(rows.isEmpty)Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(18),border:Border.all(color:theme.dividerColor.withOpacity(.2))),child:const Column(children:[Icon(Icons.inbox_outlined,size:38,color:Color(0xFF7A8D98)),SizedBox(height:8),Text('Ainda não há registros nesta seção.',style:TextStyle(fontWeight:FontWeight.w800)),SizedBox(height:4),Text('Quando você salvar uma tarefa, check-in ou ideia, ela aparecerá aqui.')]))else ...rows.map((row)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(16),border:Border.all(color:theme.dividerColor.withOpacity(.2))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:row.entries.map((e)=>Padding(padding:const EdgeInsets.only(bottom:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:105,child:Text(e.key,style:TextStyle(color:theme.colorScheme.onSurfaceVariant,fontSize:12,fontWeight:FontWeight.w700))),Expanded(child:Text(pretty(e.value),style:const TextStyle(fontSize:13)))]))).toList())))])));}
}
class _DataRepository extends RepositoryBase {
  Future<List<Map<String,Object?>>> readTable(String table) async {
    const allowed = ['calendar_events','wellness_checkins','planning','schools','classrooms','students','favorites','history','professors'];
    if (!allowed.contains(table)) return [];
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    final d = await db;
    List<Map<String,Object?>> result;
    switch (table) {
      case 'professors':
        result = await d.query('professors', where: 'id=?', whereArgs: [professorId], limit: 1);
        break;
      case 'schools':
        result = await d.query(table, where: 'professor_id=?', whereArgs: [professorId], orderBy: 'id DESC', limit: 150);
        break;
      case 'classrooms':
        result = await d.rawQuery('SELECT c.* FROM classrooms c JOIN schools s ON s.id=c.school_id WHERE s.professor_id=? ORDER BY c.id DESC LIMIT 150', [professorId]);
        break;
      case 'students':
        result = await d.rawQuery('SELECT st.* FROM students st JOIN classrooms c ON c.id=st.classroom_id JOIN schools s ON s.id=c.school_id WHERE s.professor_id=? ORDER BY st.id DESC LIMIT 150', [professorId]);
        break;
      default:
        result = await d.query(table, where: 'professor_id=?', whereArgs: [professorId], orderBy: table == 'calendar_events' || table == 'wellness_checkins' ? 'date DESC' : 'id DESC', limit: 150);
    }
    if (table == 'professors') return result.map((row) { final safe = Map<String,Object?>.from(row); safe.remove('password_hash'); return safe; }).toList();
    return result;
  }
}
