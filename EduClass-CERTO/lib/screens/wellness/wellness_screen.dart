import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import '../../services/wellness_service.dart';

class WellnessScreen extends StatefulWidget { const WellnessScreen({super.key}); @override State<WellnessScreen> createState()=>_WellnessScreenState(); }
class _WellnessScreenState extends State<WellnessScreen>{final repo=WellnessRepository();final service=WellnessService();final note=TextEditingController();String mood='Bem';String answer='';List<Map<String,Object?>> history=[];bool loading=true;
  final moods=const [('Muito bem','😄',Color(0xFF238C78)),('Bem','🙂',Color(0xFF5C9C78)),('Mais ou menos','😐',Color(0xFFD59B36)),('Cansado(a)','😴',Color(0xFF7184BD)),('Preciso de ajuda','🫶',Color(0xFFB96F8B))];
  @override void initState(){super.initState();load();}Future<void>load()async{history=await repo.all();if(mounted)setState(()=>loading=false);}
  Future<void> save()async{final now=DateTime.now();await repo.save(WellnessCheckin(date:now.toIso8601String(),mood:mood,note:note.text.trim()));final m=mood.toLowerCase();setState(()=>answer=m.contains('ajuda')?'Obrigado por registrar como você está. Você não precisa resolver tudo sozinho(a). Procure alguém de confiança para conversar. Se estiver em sofrimento intenso, o CVV atende gratuitamente pelo 188, 24 horas por dia.':m.contains('cansado')?'Parece que você está precisando de uma pausa. Se puder, escolha só uma prioridade agora, beba água e faça uma pausa curta. Você merece cuidado também.':m.contains('mais ou')?'Tudo bem não estar no melhor dia. Tente reduzir a pressão, escolher um próximo passo pequeno e conversar com alguém de confiança se isso ajudar.':'Que bom registrar esse momento. Perceber como você está é uma forma de cuidado. Tente guardar um espaço para aquilo que te faz bem.');note.clear();await load();}
  Future<void> cvv()async{final u=Uri.parse('tel:188');if(await canLaunchUrl(u)){await launchUrl(u);}else if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Você pode ligar gratuitamente para o CVV no número 188.')));}}
  int score(String m)=>m.contains('Muito bem')?5:m=='Bem'?4:m.contains('Mais ou')?3:m.contains('Cansado')?2:1;
  @override Widget build(BuildContext c) {
    final theme=Theme.of(c);
    return Scaffold(body:loading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.fromLTRB(22,22,22,36),children:[
      Row(children:[Container(width:54,height:54,decoration:BoxDecoration(color:const Color(0xFFFCE9F0),borderRadius:BorderRadius.circular(18)),child:const Icon(Icons.spa_outlined,color:Color(0xFFB55B82),size:30)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Cuidado com você',style:theme.textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),const Text('Um check-in gentil, sem julgamentos.')]))]),
      const SizedBox(height:20),
      Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE8F7F1),Color(0xFFFCECF2)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Como você está se sentindo hoje?',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800,color:Color(0xFF254D4B))),const SizedBox(height:5),const Text('Não existe resposta certa. Escolha o que combina com seu momento.',style:TextStyle(color:Color(0xFF526E6B))),const SizedBox(height:16),
        Wrap(spacing:9,runSpacing:9,children:[for(final m in moods) InkWell(
          borderRadius:BorderRadius.circular(16),onTap:()=>setState(()=>mood=m.$1),
          child:AnimatedContainer(duration:const Duration(milliseconds:180),padding:const EdgeInsets.symmetric(horizontal:12,vertical:12),decoration:BoxDecoration(color:mood==m.$1?Colors.white:Colors.white.withOpacity(.55),borderRadius:BorderRadius.circular(16),border:Border.all(color:mood==m.$1?m.$3:Colors.transparent,width:1.6)),
            child:Column(children:[Text(m.$2,style:const TextStyle(fontSize:28)),const SizedBox(height:4),Text(m.$1,style:TextStyle(fontWeight:mood==m.$1?FontWeight.w800:FontWeight.w500,fontSize:12,color:const Color(0xFF354B4B)))]),
          )),
        ]),
        const SizedBox(height:14),TextField(controller:note,maxLines:2,decoration:InputDecoration(hintText:'Quer registrar algo sobre seu dia? (opcional)',filled:true,fillColor:Colors.white.withOpacity(.8),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none))),const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:save,icon:const Icon(Icons.favorite_border),label:const Text('Salvar meu check-in'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFF2166B2),padding:const EdgeInsets.symmetric(vertical:15)))),
      ])),
      if(answer.isNotEmpty)Padding(padding:const EdgeInsets.only(top:14),child:Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFFB8DCD2))),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('🌱',style:TextStyle(fontSize:26)),const SizedBox(width:12),Expanded(child:Text(answer,style:const TextStyle(height:1.45)))]))),
      const SizedBox(height:24),Row(children:[Expanded(child:Text('Seu histórico emocional',style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),Text('${history.length} registros',style:theme.textTheme.bodySmall)]),const SizedBox(height:10),
      if(history.isEmpty)
        Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(18)),child:const Text('Seus registros aparecerão aqui depois do primeiro check-in. Cada entrada guarda a data, o sentimento escolhido e sua anotação opcional.'))
      else ...[
        Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(18),border:Border.all(color:theme.dividerColor.withOpacity(.25))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Visão dos últimos registros',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:14),
          SizedBox(height:115,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:history.take(7).toList().reversed.map((h){
            final s=score(h['mood'] as String);final selectedMood=moods.firstWhere((m)=>m.$1==h['mood'],orElse:()=>moods[2]);
            return Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[Text(selectedMood.$2,style:const TextStyle(fontSize:19)),const SizedBox(height:5),Container(height:18.0*s,width:22,decoration:BoxDecoration(color:const Color(0xFF55A99A),borderRadius:BorderRadius.circular(7))),const SizedBox(height:6),Text(DateFormat('dd/MM').format(DateTime.parse(h['date'] as String)),style:const TextStyle(fontSize:10))])));
          }).toList())),
        ])),
        const SizedBox(height:10),
        ...history.map((h){
          final d=DateTime.parse(h['date'] as String);final md=moods.firstWhere((m)=>m.$1==h['mood'],orElse:()=>moods[2]);final n=(h['note'] as String?)??'';
          return Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(16),border:Border.all(color:theme.dividerColor.withOpacity(.2))),child:Row(children:[Text(md.$2,style:const TextStyle(fontSize:28)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('No dia ${DateFormat('dd/MM/yyyy').format(d)}, você estava: ${md.$1.toLowerCase()}.',style:const TextStyle(fontWeight:FontWeight.w700)),if(n.isNotEmpty)Padding(padding:const EdgeInsets.only(top:4),child:Text(n,maxLines:3,overflow:TextOverflow.ellipsis))])),Text(DateFormat('HH:mm').format(d),style:theme.textTheme.bodySmall)]));
        }),
      ],
      const SizedBox(height:12),Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:const Color(0xFFFFF5E5),borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Row(children:[Icon(Icons.support_rounded,color:Color(0xFF98651C)),SizedBox(width:8),Expanded(child:Text('Você não precisa passar por tudo sozinho(a).',style:TextStyle(fontWeight:FontWeight.w800,color:Color(0xFF704D17))))]),const SizedBox(height:6),const Text('Se precisar conversar, procure alguém de confiança. O CVV oferece apoio emocional gratuito e sigiloso pelo 188, 24 horas por dia.',style:TextStyle(color:Color(0xFF765C30),height:1.4)),const SizedBox(height:10),Align(alignment:Alignment.centerLeft,child:FilledButton.tonalIcon(onPressed:cvv,icon:const Icon(Icons.call_outlined),label:const Text('Informações do CVV — 188')))])),
    ])));
  }
}
