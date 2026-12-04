import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import '../../services/auth_service.dart';
import '../calendar/calendar_screen.dart';
import '../data/data_screen.dart';
import '../planning/planning_screen.dart';
import '../profile/profile_screen.dart';
import '../school/school_screen.dart';
import '../classroom/turmas_hub_screen.dart';
import '../wellness/wellness_screen.dart';
import 'academic_workspace.dart';

class AppShell extends StatefulWidget {
  final VoidCallback onLogout;
  final bool isAdmin;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  const AppShell({super.key, required this.onLogout, this.isAdmin = false, this.isDarkMode = false, required this.onToggleTheme});
  @override State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  bool sidebarVisible = true;
  int? schoolToOpen;
  int _calendarRefreshVersion = 0;
  // Versão de atualização das abas acadêmicas. Ao abrir uma aba, ela consulta o SQLite novamente.
  final Map<int, int> _tabRefreshVersion = {9: 0, 10: 0, 11: 0, 12: 0};
  Professor? user;
  final auth = AuthService();
  static const labels = ['Visão geral','Escolas','Calendário','Planejamento','Espaço de apoio','Bem-estar','Materiais','Dados salvos','Meu perfil','Alunos','Chamada','Avaliações e notas','Relatórios','Turmas'];
  static const icons = [Icons.space_dashboard_outlined,Icons.apartment_outlined,Icons.calendar_month_outlined,Icons.edit_calendar_outlined,Icons.forum_outlined,Icons.spa_outlined,Icons.auto_stories_outlined,Icons.storage_outlined,Icons.person_outline,Icons.groups_2_rounded,Icons.fact_check_rounded,Icons.assignment_rounded,Icons.query_stats_rounded,Icons.groups_rounded];
  @override void initState() { super.initState(); auth.current().then((p) { if (mounted) setState(() => user = p); }); }
  List<Widget> get pages => [
    HomePage(user:user,onNavigate:(i)=>setState(()=>index=i), isAdmin:widget.isAdmin),
    SchoolScreen(onSchoolSaved: (schoolId) {
      if (!mounted) return;
      setState(() {
        schoolToOpen = schoolId;
        index = 13;
      });
    }), CalendarScreen(key: ValueKey('calendar-$_calendarRefreshVersion')), const PlanningScreen(),
    const SizedBox.shrink(), const WellnessScreen(), const SizedBox.shrink(),
    widget.isAdmin ? const DataScreen() : const _AdminOnlyPlaceholder(),
    ProfileScreen(user:user,onLogout:widget.onLogout,isDarkMode:widget.isDarkMode,onToggleTheme:widget.onToggleTheme),
    AcademicWorkspace(key: ValueKey('students-${_tabRefreshVersion[9]}'), mode:AcademicMode.students),
    AcademicWorkspace(key: ValueKey('attendance-${_tabRefreshVersion[10]}'), mode:AcademicMode.attendance),
    AcademicWorkspace(key: ValueKey('assessments-${_tabRefreshVersion[11]}'), mode:AcademicMode.assessments),
    AcademicWorkspace(key: ValueKey('reports-${_tabRefreshVersion[12]}'), mode:AcademicMode.reports),
    TurmasHubScreen(initialSchoolId: schoolToOpen),
  ];
  @override Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final pageWidgets = pages;
    // Administradoras veem apenas o painel geral, dados do sistema e perfil.
    // As ferramentas da rotina docente ficam restritas às contas de professor.
    final visiblePages = widget.isAdmin ? <int>[0,7,8] : <int>[0,1,13,9,10,11,12,2,3,5,8];
    return Scaffold(body: Row(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        width: sidebarVisible ? (wide ? 252 : 76) : 0,
        clipBehavior: Clip.hardEdge,
        color: const Color(0xFF123D70),
        child: sidebarVisible ? SafeArea(child:Column(children:[
        Padding(padding:EdgeInsets.fromLTRB(wide?18:10,18,wide?18:10,20),child:wide
          ? Image.asset('assets/educlass_logo.png',height:58,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('EduClass',style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.bold)))
          : const Icon(Icons.menu_book_rounded,color:Color(0xFF8EDFD9),size:30)),
        if(wide) const Padding(padding:EdgeInsets.fromLTRB(20,0,20,10),child:Align(alignment:Alignment.centerLeft,child:Text('ESPAÇO DO PROFESSOR',style:TextStyle(color:Color(0xFFA9C8E8),fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.4)))),
        Expanded(child:ListView(padding:EdgeInsets.zero,children:visiblePages.map((i){
          final selected=index==i;
          return Padding(padding:EdgeInsets.symmetric(horizontal:wide?10:8,vertical:3),child:Tooltip(message:labels[i],child:InkWell(
            borderRadius:BorderRadius.circular(13),onTap:()=>setState(() {
              index = i;
              // Atualiza somente a aba aberta, sem recarregar o aplicativo inteiro.
              if (_tabRefreshVersion.containsKey(i)) {
                _tabRefreshVersion[i] = (_tabRefreshVersion[i] ?? 0) + 1;
              }
              // Reconsulta o SQLite ao abrir o calendário para mostrar avaliações
              // e atividades cadastradas em outras abas.
              if (i == 2) _calendarRefreshVersion++;
            }),
            child:AnimatedContainer(duration:const Duration(milliseconds:180),padding:EdgeInsets.symmetric(horizontal:wide?13:0,vertical:13),decoration:BoxDecoration(color:selected?const Color(0xFF286CC0):Colors.transparent,borderRadius:BorderRadius.circular(13)),
              child:Row(mainAxisAlignment:wide?MainAxisAlignment.start:MainAxisAlignment.center,children:[
                Icon(icons[i],color:selected?const Color(0xFFB9F5F0):const Color(0xFFC0D4E8),size:21),
                if(wide)...[const SizedBox(width:12),Expanded(child:Text(labels[i],style:TextStyle(color:selected?Colors.white:const Color(0xFFD3E1F0),fontWeight:selected?FontWeight.w700:FontWeight.w500,fontSize:13)))],
              ]),
            ),
          )));
        }).toList())),
        Padding(padding:const EdgeInsets.fromLTRB(10,8,10,14),child:wide
          ? Column(children:[const Divider(color:Color(0xFF315981)),Row(children:[CircleAvatar(radius:17,backgroundColor:const Color(0xFF286CC0),child:Icon(widget.isAdmin?Icons.admin_panel_settings:Icons.person,color:Colors.white,size:18)),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.isAdmin?'Administradora':(user?.name??'Professor(a)'),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:12)),Text(widget.isAdmin?'Acesso administrativo':'Seu espaço de trabalho',style:const TextStyle(color:Color(0xFFA9C8E8),fontSize:10))]))]),const SizedBox(height:9),TextButton.icon(onPressed:widget.onLogout,icon:const Icon(Icons.logout,size:17),label:const Text('Sair da conta'),style:TextButton.styleFrom(foregroundColor:const Color(0xFFD3E1F0)))])
          : IconButton(tooltip:'Sair',onPressed:widget.onLogout,icon:const Icon(Icons.logout,color:Color(0xFFD3E1F0)))),
      ])) : const SizedBox.shrink(),
      ),
      Expanded(child: Column(children: [
        SizedBox(
          height: 48,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: sidebarVisible ? 'Ocultar menu' : 'Mostrar menu',
              onPressed: () => setState(() => sidebarVisible = !sidebarVisible),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
        ),
        Expanded(child: IndexedStack(
          index: index,
          children: List<Widget>.generate(
            pageWidgets.length,
            (i) => KeyedSubtree(key: ValueKey('page-$i'), child: pageWidgets[i]),
          ),
        )),
      ])),
    ]));
  }
}

class _AdminOnlyPlaceholder extends StatelessWidget {
  const _AdminOnlyPlaceholder();
  @override Widget build(BuildContext context) => const SizedBox.shrink();
}

class HomePage extends StatefulWidget {
  final Professor? user; final ValueChanged<int> onNavigate; final bool isAdmin;
  const HomePage({super.key,this.user,required this.onNavigate,this.isAdmin=false});
  @override State<HomePage> createState()=>_HomePageState();
}
class _HomePageState extends State<HomePage> {
  final schoolRepo=SchoolRepository(), cal=CalendarRepository();
  List<School> schools=[]; List<CalendarEvent> events=[]; List<Map<String,Object?>> wellness=[]; bool loading=true;
  @override void initState(){super.initState();load();}
  @override void didUpdateWidget(covariant HomePage oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.user?.id!=widget.user?.id)load();}
  Future<void> load() async {try{final id=widget.user?.id;if(id!=null)schools=await schoolRepo.all(id);events=await cal.all();wellness=await WellnessRepository().all();}catch(_){}if(mounted)setState(()=>loading=false);}
  @override Widget build(BuildContext c) {
    final theme=Theme.of(c); final today=DateFormat('EEEE, d MMMM yyyy','pt_BR').format(DateTime.now());
    final pending=events.where((e)=>!e.completed&&e.date.compareTo(DateFormat('yyyy-MM-dd').format(DateTime.now()))>=0).toList()..sort((a,b)=>a.date.compareTo(b.date));
    return Scaffold(body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.fromLTRB(26,25,26,40),children:[
      Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(today,style:theme.textTheme.bodyMedium?.copyWith(color:theme.colorScheme.onSurfaceVariant)),const SizedBox(height:8),Text(widget.isAdmin ? 'Painel de controle 👋' : 'Olá, ${widget.user?.name.split(' ').first??'professor(a)'} 👋',style:theme.textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w900,letterSpacing:-.6)),const SizedBox(height:5),Text(widget.isAdmin ? 'Acompanhe os dados e a organização do EduClass.' : 'Vamos deixar sua rotina mais leve e organizada?')])),]),
      const SizedBox(height:24),
      Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF143A4A),Color(0xFF2166B2)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(25)),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.isAdmin ? 'CENTRAL DE ADMINISTRAÇÃO' : 'SEU DIA, DO SEU JEITO',style:const TextStyle(color:Color(0xFFA9E8D8),fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.6)),const SizedBox(height:10),Text(widget.isAdmin ? 'Controle o sistema.\nMantenha tudo organizado.' : 'Planeje com clareza.\nCuide de você também.',style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w800,height:1.2)),const SizedBox(height:14),FilledButton.tonalIcon(onPressed:()=>widget.onNavigate(widget.isAdmin ? 7 : 2),icon:Icon(widget.isAdmin ? Icons.admin_panel_settings_outlined : Icons.add),label:Text(widget.isAdmin ? 'Abrir controle de dados' : 'Organizar meu dia'),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xFF174B91)))])),const SizedBox(width:12),const Icon(Icons.auto_awesome_rounded,size:70,color:Color(0xFF9AE3D1))])),
      const SizedBox(height:18),
      GridView.count(crossAxisCount:MediaQuery.sizeOf(c).width>1100?4:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:12,mainAxisSpacing:12,childAspectRatio:2.1,children:widget.isAdmin ? [_stat(c,'Escolas cadastradas','${schools.length}',Icons.apartment_outlined,const Color(0xFF4779C7)),_stat(c,'Registros de calendário','${events.length}',Icons.calendar_month_outlined,const Color(0xFF21A6A1)),_stat(c,'Check-ins registrados','${wellness.length}',Icons.favorite_outline,const Color(0xFFB96F8B)),_stat(c,'Pendências','${pending.length}',Icons.checklist_rounded,const Color(0xFFCB8B2C))] : [_stat(c,'Escolas','${schools.length}',Icons.apartment_outlined,const Color(0xFF4779C7)),_stat(c,'Pendências','${pending.length}',Icons.checklist_rounded,const Color(0xFFCB8B2C)),_stat(c,'Compromissos','${events.length}',Icons.calendar_month_outlined,const Color(0xFF21A6A1)),_stat(c,'Check-ins','${wellness.length}',Icons.favorite_outline,const Color(0xFFB96F8B))]),
      const SizedBox(height:24),Row(children:[Expanded(child:Text('Acesso rápido',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),TextButton(onPressed:()=>widget.onNavigate(1),child:const Text('Ver espaços'))]),const SizedBox(height:10),
      Wrap(spacing:10,runSpacing:10,children:widget.isAdmin ? [_shortcut(c,Icons.storage_outlined,'Dados do sistema','Consultar registros',7)] : [_shortcut(c,Icons.apartment_outlined,'Escolas e turmas','Organizar unidades',1),_shortcut(c,Icons.calendar_month,'Calendário','Aulas e prazos',2),_shortcut(c,Icons.spa_outlined,'Bem-estar','Como você está?',5),_shortcut(c,Icons.edit_note,'Planejamento','Suas ideias salvas',3)]),
      if(!widget.isAdmin)...[const SizedBox(height:25),Row(children:[Expanded(child:Text('Próximas pendências',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),TextButton(onPressed:()=>widget.onNavigate(2),child:const Text('Abrir calendário'))]),const SizedBox(height:9),
      if(loading)const Center(child:CircularProgressIndicator()) else if(pending.isEmpty) Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(18),border:Border.all(color:theme.dividerColor.withOpacity(.2))),child:const Row(children:[Icon(Icons.check_circle_outline,color:Color(0xFF168A79),size:28),SizedBox(width:12),Expanded(child:Text('Tudo tranquilo por aqui. Adicione uma tarefa no calendário quando precisar.'))])) else ...pending.take(4).map((e)=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(16),border:Border.all(color:theme.dividerColor.withOpacity(.2))),child:Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFFE4EEFC),borderRadius:BorderRadius.circular(13)),child:const Icon(Icons.event_note,color:Color(0xFF2166B2))),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e.title,style:const TextStyle(fontWeight:FontWeight.w800)),Text('${e.date} • ${e.time.isEmpty?'sem horário':e.time}${e.school.isEmpty?'':' • ${e.school}'}',style:theme.textTheme.bodySmall)])),Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:const Color(0xFFFFF2D9),borderRadius:BorderRadius.circular(20)),child:Text(e.type,style:const TextStyle(fontSize:11,color:Color(0xFF9B691B),fontWeight:FontWeight.w700)))])))],
    ])));
  }
  Widget _stat(BuildContext c,String label,String value,IconData icon,Color color)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(c).cardColor,borderRadius:BorderRadius.circular(18),border:Border.all(color:Theme.of(c).dividerColor.withOpacity(.25))),child:Row(children:[Container(width:40,height:40,decoration:BoxDecoration(color:color.withOpacity(.12),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:color)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900)),Text(label,style:TextStyle(color:Theme.of(c).colorScheme.onSurfaceVariant,fontSize:12))]))]));
  Widget _shortcut(BuildContext c,IconData icon,String title,String subtitle,int page)=>SizedBox(width:MediaQuery.sizeOf(c).width>1000?220:190,child:InkWell(borderRadius:BorderRadius.circular(17),onTap:()=>widget.onNavigate(page),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(c).cardColor,borderRadius:BorderRadius.circular(17),border:Border.all(color:Theme.of(c).dividerColor.withOpacity(.25))),child:Row(children:[Icon(icon,color:const Color(0xFF2166B2),size:25),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),Text(subtitle,style:Theme.of(c).textTheme.bodySmall)]))]))));
}
