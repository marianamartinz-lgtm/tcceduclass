import 'package:google_sign_in/google_sign_in.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';

class GoogleAuthService {
  final GoogleSignIn _google = GoogleSignIn.instance;
  final ProfessorRepository repo=ProfessorRepository();
  bool _initialized=false;
  Future<Professor?> signIn() async {
    if(!_initialized){await _google.initialize(); _initialized=true;}
    final account=await _google.authenticate();
    final email=account.email.trim().toLowerCase();
    var p=await repo.byEmail(email);
    if(p==null){final id=await repo.create(Professor(name:account.displayName ?? 'Professor',email:email,passwordHash:'GOOGLE_ACCOUNT',photoUrl:account.photoUrl)); p=await repo.byId(id);} 
    return p;
  }
  Future<void> signOut() async { await _google.signOut(); }
}
