import 'package:sqflite/sqflite.dart';
import '../core/database/repository_base.dart';
import '../models/models.dart';

class ProfessorRepository extends RepositoryBase {
  Future<int> create(Professor p) async {
    final values = p.toMap()..remove('id');
    values['created_at'] = DateTime.now().toIso8601String();
    return (await db).insert('professors', values);
  }
  Future<Professor?> login(String email, String passwordHash) async { final rows=await (await db).query('professors',where:'email=? AND password_hash=?',whereArgs:[email,passwordHash],limit:1); return rows.isEmpty?null:Professor.fromMap(rows.first); }
  Future<Professor?> byId(int id) async { final r=await (await db).query('professors',where:'id=?',whereArgs:[id],limit:1); return r.isEmpty?null:Professor.fromMap(r.first); }
  Future<Professor?> byEmail(String email) async { final r=await (await db).query('professors',where:'email=?',whereArgs:[email],limit:1); return r.isEmpty?null:Professor.fromMap(r.first); }
}
class SchoolRepository extends RepositoryBase {
  Future<List<School>> all(int professorId) async { final id=await currentProfessorId; if(id==null || id!=professorId)return []; return (await (await db).query('schools',where:'professor_id=?',whereArgs:[id],orderBy:'name')).map(School.fromMap).toList(); }

  /// Salva a escola garantindo os campos obrigatórios da tabela.
  /// A coluna created_at é NOT NULL no SQLite e precisa ser preenchida no INSERT.
  Future<int> save(School s) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null || s.professorId != professorId) throw StateError('Escola não pertence à conta atual.');
    final values = s.toMap()..remove('id');
    if (s.id == null) {
      values['created_at'] = DateTime.now().toIso8601String();
      return database.insert('schools', values);
    }
    return database.update('schools', values, where: 'id=? AND professor_id=?', whereArgs: [s.id, s.professorId]);
  }

  Future<void> delete(int id) async {
    final database = await db; final professorId = await currentProfessorId;
    if (professorId == null) return;
    await database.delete('schools', where: 'id=? AND professor_id=?', whereArgs: [id, professorId]);
  }
}
class ClassroomRepository extends RepositoryBase {
  Future<List<Classroom>> all(int schoolId) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    final rows = await database.rawQuery(
      'SELECT c.* FROM classrooms c JOIN schools s ON s.id=c.school_id WHERE c.school_id=? AND s.professor_id=? ORDER BY c.name',
      [schoolId, professorId],
    );
    if (rows.isEmpty) return [];
    final ids = rows.map((r) => r['id'] as int).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final scheduleRows = await database.query('classroom_schedules',
      where: 'classroom_id IN ($placeholders)', whereArgs: ids, orderBy: 'id');
    final schedulesByClass = <int, List<ClassroomSchedule>>{};
    for (final row in scheduleRows) {
      final id = row['classroom_id'] as int;
      (schedulesByClass[id] ??= []).add(ClassroomSchedule.fromMap(row));
    }
    return rows.map((row) {
      final c = Classroom.fromMap(row);
      return Classroom(id: c.id, schoolId: c.schoolId, name: c.name, grade: c.grade,
        subject: c.subject, daysOfWeek: c.daysOfWeek, startTime: c.startTime,
        endTime: c.endTime, schoolYear: c.schoolYear, teacherName: c.teacherName,
        active: c.active, schedules: schedulesByClass[c.id] ?? const []);
    }).toList();
  }

  Future<Classroom?> byId(int classroomId) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) return null;

    final rows = await database.rawQuery(
      'SELECT c.* FROM classrooms c JOIN schools s ON s.id=c.school_id '
      'WHERE c.id=? AND s.professor_id=? LIMIT 1',
      [classroomId, professorId],
    );
    if (rows.isEmpty) return null;

    final scheduleRows = await database.query(
      'classroom_schedules',
      where: 'classroom_id=?',
      whereArgs: [classroomId],
      orderBy: 'id',
    );
    final classroom = Classroom.fromMap(rows.first);
    return Classroom(
      id: classroom.id,
      schoolId: classroom.schoolId,
      name: classroom.name,
      grade: classroom.grade,
      subject: classroom.subject,
      daysOfWeek: classroom.daysOfWeek,
      startTime: classroom.startTime,
      endTime: classroom.endTime,
      schoolYear: classroom.schoolYear,
      teacherName: classroom.teacherName,
      active: classroom.active,
      schedules: scheduleRows.map(ClassroomSchedule.fromMap).toList(),
    );
  }

  Future<int> save(Classroom c) async {
    final database = await db;
    if (!await ownsClassroom(database, c.id ?? -1) && c.id != null) {
      throw StateError('Você não tem permissão para alterar esta turma.');
    }
    final professorId = await currentProfessorId;
    final school = await database.query('schools', columns: ['id'], where: 'id=? AND professor_id=?', whereArgs: [c.schoolId, professorId], limit: 1);
    if (school.isEmpty) throw StateError('Escola não pertence à conta atual.');
    return database.transaction((txn) async {
      final values = c.toMap()..remove('id');
      int classroomId;
      if (c.id == null) {
        values['created_at'] = now();
        classroomId = await txn.insert('classrooms', values);
      } else {
        classroomId = c.id!;
        await txn.update('classrooms', values, where: 'id=?', whereArgs: [classroomId]);
        await txn.delete('classroom_schedules', where: 'classroom_id=?', whereArgs: [classroomId]);
      }
      for (final schedule in c.schedules) {
        await txn.insert('classroom_schedules', {
          'classroom_id': classroomId,
          'day_of_week': schedule.dayOfWeek,
          'start_time': schedule.startTime,
          'end_time': schedule.endTime,
        });
      }
      return classroomId;
    });
  }
  Future<void> delete(int id) async { final database=await db; if(await ownsClassroom(database,id)) await database.delete('classrooms',where:'id=?',whereArgs:[id]); }
}
class StudentRepository extends RepositoryBase {
  Future<List<Student>> all(int classroomId) async { final database=await db; if(!await ownsClassroom(database,classroomId)) return []; return (await database.query('students',where:'classroom_id=? AND active=1',whereArgs:[classroomId],orderBy:'name')).map(Student.fromMap).toList(); }
  Future<int> save(Student s) async {
    final database = await db;
    if (s.classroomId == null || !await ownsClassroom(database, s.classroomId!)) throw StateError('Turma não pertence à conta atual.');
    final values = s.toMap()..remove('id');
    if (s.id == null) {
      values['created_at'] = now();
      return database.insert('students', values);
    }
    return database.update('students', values, where: 'id=? AND classroom_id=?', whereArgs: [s.id, s.classroomId]);
  }
  Future<int> importNames(int classroomId, Iterable<String> names) async {
    final database = await db;
    if (!await ownsClassroom(database, classroomId)) throw StateError('Turma não pertence à conta atual.');
    var count = 0;
    await database.transaction((txn) async {
      // Carrega os nomes existentes uma única vez. Isso evita uma consulta
      // ao SQLite para cada aluno e deixa a importação de listas grandes mais rápida.
      final existingRows = await txn.query(
        'students',
        columns: ['name'],
        where: 'classroom_id=?',
        whereArgs: [classroomId],
      );
      final knownNames = existingRows
          .map((row) => (row['name'] ?? '').toString().trim().toLowerCase())
          .where((name) => name.isNotEmpty)
          .toSet();
      final batch = txn.batch();
      final createdAt = now();
      for (final raw in names) {
        final name = raw.trim();
        final key = name.toLowerCase();
        if (name.isEmpty || !knownNames.add(key)) continue;
        batch.insert('students', {
          'classroom_id': classroomId,
          'name': name,
          'email': '',
          'active': 1,
          'created_at': createdAt,
        });
        count++;
      }
      await batch.commit(noResult: true);
    });
    return count;
  }
  Future<List<Map<String, Object?>>> reportRows(int classroomId) async { final database=await db; if(!await ownsClassroom(database,classroomId)) return []; return await database.rawQuery('''
    SELECT s.id, s.name, s.email,
      ((SELECT COUNT(*) FROM attendance_records ar JOIN attendance_sessions ss ON ss.id=ar.session_id WHERE ar.student_id=s.id AND ss.classroom_id=s.classroom_id) + (SELECT COUNT(*) FROM attendances olda WHERE olda.student_id=s.id AND NOT EXISTS (SELECT 1 FROM attendance_sessions oldss WHERE oldss.classroom_id=s.classroom_id AND oldss.date=olda.date))) AS attendance_total,
      ((SELECT COUNT(*) FROM attendance_records ar JOIN attendance_sessions ss ON ss.id=ar.session_id WHERE ar.student_id=s.id AND ar.status='present' AND ss.classroom_id=s.classroom_id) + (SELECT COUNT(*) FROM attendances olda WHERE olda.student_id=s.id AND olda.present=1 AND NOT EXISTS (SELECT 1 FROM attendance_sessions oldss WHERE oldss.classroom_id=s.classroom_id AND oldss.date=olda.date))) AS present_total,
      ((SELECT COUNT(*) FROM attendance_records ar JOIN attendance_sessions ss ON ss.id=ar.session_id WHERE ar.student_id=s.id AND ar.status='justified' AND ss.classroom_id=s.classroom_id) + (SELECT COUNT(*) FROM attendances olda WHERE olda.student_id=s.id AND olda.status='justified' AND NOT EXISTS (SELECT 1 FROM attendance_sessions oldss WHERE oldss.classroom_id=s.classroom_id AND oldss.date=olda.date))) AS justified_total,
      (SELECT AVG(g.value) FROM grades g JOIN assessments a ON a.id=g.assessment_id WHERE g.student_id=s.id AND a.classroom_id=s.classroom_id) AS average_grade,
      (SELECT COUNT(*) FROM grades g JOIN assessments a ON a.id=g.assessment_id WHERE g.student_id=s.id AND a.classroom_id=s.classroom_id) AS grades_total
    FROM students s WHERE s.classroom_id=? AND s.active=1 ORDER BY s.name
  ''', [classroomId]); }
  Future<void> delete(int id) async { final database=await db; final professorId=await currentProfessorId; if(professorId==null)return; await database.delete('students', where: 'id=? AND classroom_id IN (SELECT c.id FROM classrooms c JOIN schools sc ON sc.id=c.school_id WHERE sc.professor_id=?)', whereArgs: [id, professorId]); }
}
class AttendanceRepository extends RepositoryBase {
  Future<void> save(Attendance a) async {
    final database = await db;
    final professorId = await currentProfessorId;
    final owned = await database.rawQuery('SELECT st.id FROM students st JOIN classrooms c ON c.id=st.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE st.id=? AND sc.professor_id=?', [a.studentId, professorId]);
    if (owned.isEmpty) throw StateError('Aluno não pertence à conta atual.');
    final values = a.toMap()..remove('id');
    final rows = await database.query('attendances', where: 'student_id=? AND date=?', whereArgs: [a.studentId, a.date], limit: 1);
    if (rows.isEmpty) { await database.insert('attendances', values); }
    else { await database.update('attendances', values, where: 'id=?', whereArgs: [rows.first['id']]); }
  }
  Future<void> saveSession({required int classroomId, required String date, required String subject, required Map<int, String> statuses, Map<int, String> notes = const {}}) async {
    final database = await db;
    if (!await ownsClassroom(database, classroomId)) {
      throw StateError('Turma não pertence à conta atual. Faça login novamente e tente outra vez.');
    }
    if (statuses.isEmpty) throw StateError('Não há alunos para registrar nesta chamada.');
    const allowed = {'present', 'absent', 'justified'};
    await database.transaction((txn) async {
      // Valida todos os alunos antes de gravar qualquer item: evita chamada parcial ou cruzada.
      final ids = statuses.keys.toList();
      final placeholders = List.filled(ids.length, '?').join(',');
      final validStudents = await txn.rawQuery(
        'SELECT id FROM students WHERE classroom_id=? AND active=1 AND id IN ($placeholders)',
        [classroomId, ...ids],
      );
      if (validStudents.length != ids.length || statuses.values.any((v) => !allowed.contains(v))) {
        throw StateError('A lista contém aluno de outra turma ou situação inválida. A chamada não foi alterada.');
      }
      final found = await txn.query('attendance_sessions',
        columns: ['id'], where: 'classroom_id=? AND date=? AND subject=?',
        whereArgs: [classroomId, date, subject], limit: 1);
      final int sessionId = found.isEmpty
        ? await txn.insert('attendance_sessions', {'classroom_id': classroomId, 'date': date, 'subject': subject, 'created_at': now()})
        : found.first['id'] as int;

      for (final entry in statuses.entries) {
        final note = notes[entry.key] ?? '';
        await txn.insert('attendance_records', {
          'session_id': sessionId, 'student_id': entry.key,
          'status': entry.value, 'note': note,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        final legacyValues = {
          'student_id': entry.key, 'date': date,
          'present': entry.value == 'present' ? 1 : 0,
          'status': entry.value, 'note': note,
          'subject': subject, 'classroom_id': classroomId,
        };
        await txn.insert('attendances', legacyValues, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
  Future<List<Map<String, Object?>>> history(int classroomId) async { final database=await db; if(!await ownsClassroom(database,classroomId)) return []; return await database.rawQuery('''SELECT ss.id, ss.date, ss.subject, COUNT(ar.id) AS marked, SUM(CASE WHEN ar.status='present' THEN 1 ELSE 0 END) AS present_count, SUM(CASE WHEN ar.status='absent' THEN 1 ELSE 0 END) AS absent_count, SUM(CASE WHEN ar.status='justified' THEN 1 ELSE 0 END) AS justified_count FROM attendance_sessions ss LEFT JOIN attendance_records ar ON ar.session_id=ss.id WHERE ss.classroom_id=? GROUP BY ss.id ORDER BY ss.date DESC, ss.id DESC''', [classroomId]); }
  Future<List<Map<String, Object?>>> sessionRecords(int sessionId) async { final database=await db; final professorId=await currentProfessorId; if(professorId==null)return []; return await database.rawQuery('SELECT ar.*, s.name AS student_name FROM attendance_records ar JOIN students s ON s.id=ar.student_id JOIN attendance_sessions ss ON ss.id=ar.session_id JOIN classrooms c ON c.id=ss.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE ar.session_id=? AND sc.professor_id=? AND s.classroom_id=c.id ORDER BY s.name', [sessionId, professorId]); }
  Future<List<Attendance>> forStudent(int id) async { final database=await db; final professorId=await currentProfessorId; if(professorId==null)return []; final rows=await database.rawQuery('SELECT a.* FROM attendances a JOIN students st ON st.id=a.student_id JOIN classrooms c ON c.id=st.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE st.id=? AND sc.professor_id=? ORDER BY a.date DESC', [id, professorId]); return rows.map(Attendance.fromMap).toList(); }
  Future<Map<String,int>> summary(int classroomId) async {
    final database=await db; if(!await ownsClassroom(database,classroomId)) return {'present':0,'absent':0,'justified':0};
    final rows = await database.rawQuery('''
      SELECT status, COUNT(*) AS total FROM (
        SELECT ar.status AS status FROM attendance_records ar JOIN attendance_sessions ss ON ss.id=ar.session_id WHERE ss.classroom_id=?
        UNION ALL
        SELECT a.status AS status FROM attendances a JOIN students s ON s.id=a.student_id WHERE s.classroom_id=? AND NOT EXISTS (SELECT 1 FROM attendance_sessions ss WHERE ss.classroom_id=s.classroom_id AND ss.date=a.date)
      ) GROUP BY status
    ''', [classroomId, classroomId]);
    final result = <String, int>{'present': 0, 'absent': 0, 'justified': 0};
    for (final row in rows) { final status = row['status']?.toString() ?? 'absent'; result[status] = (row['total'] as num).toInt(); }
    return result;
  }
}
class AssessmentRepository extends RepositoryBase {
  Future<int> save(Assessment a) async {
    final database = await db;
    if (a.classroomId == null || !await ownsClassroom(database, a.classroomId!)) throw StateError('Turma não pertence à conta atual.');
    if (a.id != null) { final existing=await database.query('assessments', columns:['id'], where:'id=? AND classroom_id=?', whereArgs:[a.id,a.classroomId], limit:1); if(existing.isEmpty) throw StateError('Avaliação não pertence à turma informada.'); }
    return database.transaction((txn) async {
      final values = a.toMap()..remove('id');
      int id;
      if (a.id == null) { id = await txn.insert('assessments', values); }
      else { id = a.id!; await txn.update('assessments', values, where: 'id=?', whereArgs: [id]); }
      final events = await txn.query('calendar_events', where: 'assessment_id=?', whereArgs: [id], limit: 1);
      final eventValues = {'professor_id': await currentProfessorId, 'title': a.title, 'date': a.date, 'type': a.assessmentType == 'prova' ? 'Prova' : (a.assessmentType == 'atividade' ? 'Atividade' : 'Trabalho'), 'description': a.description, 'classroom_id': a.classroomId, 'subject': a.subject, 'assessment_id': id, 'completed': 0};
      if (events.isEmpty) { await txn.insert('calendar_events', eventValues); }
      else { await txn.update('calendar_events', eventValues, where: 'id=?', whereArgs: [events.first['id']]); }
      return id;
    });
  }
  Future<List<Assessment>> all(int classroomId) async { final database=await db; if(!await ownsClassroom(database,classroomId))return []; return (await database.query('assessments',where:'classroom_id=?',whereArgs:[classroomId],orderBy:'date DESC')).map(Assessment.fromMap).toList(); }
  Future<void> saveGrade(Grade g) async {
    final database = await db;
    final valid = await database.rawQuery('SELECT a.id FROM assessments a JOIN classrooms c ON c.id=a.classroom_id JOIN schools sc ON sc.id=c.school_id JOIN students s ON s.id=? AND s.classroom_id=c.id WHERE a.id=? AND sc.professor_id=?', [g.studentId, g.assessmentId, await currentProfessorId]);
    if(valid.isEmpty) throw StateError('Aluno ou avaliação não pertence à conta/turma atual.');
    await database.transaction((txn) async {
      final rows = await txn.query('grades', columns: ['id'], where: 'assessment_id=? AND student_id=?', whereArgs: [g.assessmentId, g.studentId], limit: 1);
      if (rows.isEmpty) {
        await txn.insert('grades', g.toMap()..remove('id'));
      } else {
        await txn.update('grades', {'value': g.value}, where: 'id=?', whereArgs: [rows.first['id']]);
      }
    });
  }
  Future<Map<int, double>> gradesForAssessment(int assessmentId) async {
    final database=await db; final professorId=await currentProfessorId; if(professorId==null)return {};
    final allowed=await database.rawQuery('SELECT a.id FROM assessments a JOIN classrooms c ON c.id=a.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE a.id=? AND sc.professor_id=?', [assessmentId,professorId]); if(allowed.isEmpty)return {};
    final rows = await database.query('grades', where: 'assessment_id=?', whereArgs: [assessmentId]);
    return {for (final row in rows) row['student_id'] as int: (row['value'] as num).toDouble()};
  }
  Future<double?> averageForStudent(int studentId) async { final database=await db; final professorId=await currentProfessorId; if(professorId==null)return null; final r=await database.rawQuery('SELECT AVG(g.value) avg FROM grades g JOIN students s ON s.id=g.student_id JOIN classrooms c ON c.id=s.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE g.student_id=? AND sc.professor_id=?',[studentId,professorId]); return (r.first['avg'] as num?)?.toDouble(); }
  Future<List<Map<String, Object?>>> gradesWithStudents(int assessmentId) async { final database=await db; final professorId=await currentProfessorId; if(professorId==null)return []; return database.rawQuery('SELECT g.*, s.name AS student_name FROM grades g JOIN students s ON s.id=g.student_id JOIN assessments a ON a.id=g.assessment_id JOIN classrooms c ON c.id=a.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE g.assessment_id=? AND sc.professor_id=? AND s.classroom_id=c.id ORDER BY s.name', [assessmentId,professorId]); }
}
class CalendarRepository extends RepositoryBase {
  Future<List<CalendarEvent>> all() async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    final rows = await database.query('calendar_events', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'date');
    return rows.map(CalendarEvent.fromMap).toList();
  }

  Future<int> save(CalendarEvent e) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) throw StateError('Faça login para salvar uma tarefa.');
    if (e.classroomId != null && !await ownsClassroom(database, e.classroomId!)) {
      throw StateError('A turma selecionada não pertence à conta atual.');
    }
    if (e.assessmentId != null) {
      final linked = await database.rawQuery('''SELECT a.id FROM assessments a JOIN classrooms c ON c.id=a.classroom_id JOIN schools s ON s.id=c.school_id WHERE a.id=? AND s.professor_id=? LIMIT 1''', [e.assessmentId, professorId]);
      if (linked.isEmpty) throw StateError('A avaliação vinculada não pertence à conta atual.');
    }
    final values = e.toMap()..remove('id');
    values['professor_id'] = professorId;
    if (e.id == null) return database.insert('calendar_events', values);
    final changed = await database.update('calendar_events', values, where: 'id=? AND professor_id=?', whereArgs: [e.id, professorId]);
    if (changed == 0) throw StateError('Tarefa não encontrada nesta conta.');
    return e.id!;
  }

  Future<void> delete(int id) async {
    final professorId = await currentProfessorId;
    if (professorId == null) return;
    await (await db).delete('calendar_events', where: 'id=? AND professor_id=?', whereArgs: [id, professorId]);
  }
}

class MaterialRepository extends RepositoryBase {
  Future<List<MaterialItem>> all() async {
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    final rows = await (await db).query('materials', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'title');
    return rows.map(MaterialItem.fromMap).toList();
  }
  Future<int> save(MaterialItem m) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) throw StateError('Faça login para salvar materiais.');
    final values = m.toMap()..remove('id');
    values['professor_id'] = professorId;
    if (m.id == null) return database.insert('materials', values);
    final changed = await database.update('materials', values, where: 'id=? AND professor_id=?', whereArgs: [m.id, professorId]);
    if (changed == 0) throw StateError('Material não encontrado nesta conta.');
    return m.id!;
  }
}
class FavoritesRepository extends RepositoryBase {
  Future<bool> isFavorite(String type, String id) async {
    final professorId = await currentProfessorId;
    if (professorId == null) return false;
    return (await (await db).query('favorites', where: 'professor_id=? AND type=? AND external_id=?', whereArgs: [professorId, type, id], limit: 1)).isNotEmpty;
  }
  Future<void> toggle(Favorite f) async {
    final database = await db;
    final professorId = await currentProfessorId;
    if (professorId == null) throw StateError('Faça login para salvar favoritos.');
    final existing = await database.query('favorites', where: 'professor_id=? AND type=? AND external_id=?', whereArgs: [professorId, f.type, f.externalId], limit: 1);
    if (existing.isNotEmpty) {
      await database.delete('favorites', where: 'id=? AND professor_id=?', whereArgs: [existing.first['id'], professorId]);
    } else {
      final values = f.toMap()..remove('id');
      values['professor_id'] = professorId;
      await database.insert('favorites', values, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }
  Future<List<Favorite>> all() async {
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    final rows = await (await db).query('favorites', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'id DESC');
    return rows.map((m) => Favorite(id:m['id'] as int?,type:m['type'] as String,externalId:m['external_id'] as String,title:m['title'] as String,url:m['url'] as String? ?? '',thumbnail:m['thumbnail'] as String? ?? '')).toList();
  }
}
class HistoryRepository extends RepositoryBase {
  Future<void> add({required String type, required String externalId, required String title, String url = ''}) async {
    final professorId = await currentProfessorId;
    if (professorId == null) return;
    await (await db).insert('history', {'professor_id': professorId, 'type': type, 'external_id': externalId, 'title': title, 'url': url, 'accessed_at': now()});
  }
  Future<List<Map<String, Object?>>> all() async {
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    return (await db).query('history', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'accessed_at DESC', limit: 100);
  }
}
class WellnessRepository extends RepositoryBase {
  Future<int> save(WellnessCheckin c) async {
    final professorId = await currentProfessorId;
    if (professorId == null) throw StateError('Faça login para salvar seu registro.');
    final values = c.toMap()..remove('id');
    values['professor_id'] = professorId;
    return (await db).insert('wellness_checkins', values);
  }
  Future<List<Map<String, Object?>>> all() async {
    final professorId = await currentProfessorId;
    if (professorId == null) return [];
    return (await db).query('wellness_checkins', where: 'professor_id=?', whereArgs: [professorId], orderBy: 'date DESC');
  }
}
