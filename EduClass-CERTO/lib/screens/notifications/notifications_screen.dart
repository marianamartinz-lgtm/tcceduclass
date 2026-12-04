import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';
import '../../core/database/repository_base.dart';
class NotificationsScreen extends StatefulWidget{const NotificationsScreen({super.key});@override State<NotificationsScreen> createState()=>_NotificationsScreenState();}
class _NotificationsScreenState extends State<NotificationsScreen>{final RepositoryBase _repo = _NotificationRepository();List<Map<String,Object?>> items=[];@override void initState(){super.initState();load();}Future<void>load()async{final professorId=await _repo.currentProfessorId;if(professorId==null){items=[];}else{final d=await DatabaseHelper.instance.database;items=await d.query('notifications',where:'professor_id=?',whereArgs:[professorId],orderBy:'date DESC');}if(mounted)setState((){});} @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Notificações')),body:items.isEmpty?const Center(child:Text('Nenhuma notificação no momento.')):ListView.builder(itemCount:items.length,itemBuilder:(_,i)=>ListTile(leading:const Icon(Icons.notifications_none),title:Text(items[i]['title'] as String),subtitle:Text(items[i]['body'] as String))));}

class _NotificationRepository extends RepositoryBase {}
