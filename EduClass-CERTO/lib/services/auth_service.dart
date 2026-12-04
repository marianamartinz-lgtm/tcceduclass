import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';

class AuthService {
  final ProfessorRepository repo=ProfessorRepository();
  String hash(String value)=>sha256.convert(utf8.encode(value)).toString();
  Future<Professor> register(String name,String email,String password,{required String municipality,required String state,required String city,required String schoolName,required int numberOfClasses,required String years,required String subjects}) async {
    final exists=await repo.byEmail(email.trim().toLowerCase()); if(exists!=null) throw Exception('Este e-mail já está cadastrado.');
    final id=await repo.create(Professor(name:name.trim(),email:email.trim().toLowerCase(),passwordHash:hash(password),photoUrl:null,municipality:municipality.trim(),state:state.trim().toUpperCase(),city:city.trim(),schoolName:schoolName.trim(),numberOfClasses:numberOfClasses,years:years.trim(),subjects:subjects.trim()));
    final p=await repo.byId(id); if(p==null) throw Exception('Não foi possível criar o usuário.'); await _set(p); return p;
  }
  Future<Professor> login(String email,String password) async { final p=await repo.login(email.trim().toLowerCase(),hash(password)); if(p==null) throw Exception('E-mail ou senha inválidos.'); await _set(p); return p; }
  Future<void> _set(Professor p) async {final sp=await SharedPreferences.getInstance(); await sp.setInt('user_id',p.id!);}
  Future<int?> currentId() async => (await SharedPreferences.getInstance()).getInt('user_id');
  Future<void> logout() async => (await SharedPreferences.getInstance()).remove('user_id');
  Future<Professor?> current() async {final id=await currentId(); return id==null?null:repo.byId(id);}
}
