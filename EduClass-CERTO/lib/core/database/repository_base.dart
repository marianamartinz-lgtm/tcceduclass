import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class RepositoryBase {
  Future<Database> get db async => DatabaseHelper.instance.database;
  String now() => DateTime.now().toIso8601String();

  Future<int?> get currentProfessorId async =>
      (await SharedPreferences.getInstance()).getInt('user_id');

  Future<bool> ownsClassroom(Database database, int classroomId) async {
    final professorId = await currentProfessorId;
    if (professorId == null) return false;
    final rows = await database.rawQuery(
      'SELECT c.id FROM classrooms c JOIN schools s ON s.id=c.school_id WHERE c.id=? AND s.professor_id=? LIMIT 1',
      [classroomId, professorId],
    );
    return rows.isNotEmpty;
  }
}
