import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final instance = DatabaseHelper._();
  Database? _db;
  Future<Database> get database async => _db ??= await _open();
  Future<Database> _open() async {
    // No navegador, use um nome de banco relativo: getDatabasesPath() não é suportado
    // por todas as implementações Web do sqflite. O banco fica persistido no IndexedDB.
    final dbPath = kIsWeb ? 'educlass_web.db' : join(await getDatabasesPath(), 'educlass.db');
    return openDatabase(dbPath, version: 11, onConfigure: (db) async {
      // O adaptador sqflite_common_ffi_web pode retornar resultado nulo para PRAGMA
      // no Chrome. Ativamos as chaves estrangeiras apenas nos bancos nativos.
      if (!kIsWeb) {
        await db.execute('PRAGMA foreign_keys = ON');
      }
    }, onCreate: (db, version) async {
      await db.transaction((txn) async {
        await txn.execute('CREATE TABLE professors(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, email TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, photo_url TEXT, municipality TEXT, state TEXT, city TEXT, school_name TEXT, number_of_classes INTEGER NOT NULL DEFAULT 0, years TEXT, subjects TEXT, created_at TEXT NOT NULL)');
        await txn.execute('CREATE TABLE schools(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER NOT NULL, name TEXT NOT NULL, city TEXT, state TEXT, cep TEXT, address TEXT, neighborhood TEXT, complement TEXT, created_at TEXT NOT NULL, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE classrooms(id INTEGER PRIMARY KEY AUTOINCREMENT, school_id INTEGER NOT NULL, name TEXT NOT NULL, grade TEXT, subject TEXT, days_of_week TEXT, start_time TEXT, end_time TEXT, school_year TEXT, teacher_name TEXT, active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL, FOREIGN KEY(school_id) REFERENCES schools(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE classroom_schedules(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, day_of_week TEXT NOT NULL, start_time TEXT NOT NULL, end_time TEXT NOT NULL, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)');
        await txn.execute('CREATE INDEX idx_classroom_schedules_classroom ON classroom_schedules(classroom_id)');
        await txn.execute('CREATE TABLE students(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, name TEXT NOT NULL, email TEXT, active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE attendances(id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL, date TEXT NOT NULL, present INTEGER NOT NULL, status TEXT NOT NULL DEFAULT \'present\', note TEXT, subject TEXT, classroom_id INTEGER, FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE SET NULL, UNIQUE(student_id,date))');
        await txn.execute('CREATE TABLE assessments(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, title TEXT NOT NULL, date TEXT NOT NULL, description TEXT, criteria TEXT, max_value REAL NOT NULL DEFAULT 10, assessment_type TEXT NOT NULL DEFAULT \'atividade\', subject TEXT, period TEXT, notes TEXT, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE grades(id INTEGER PRIMARY KEY AUTOINCREMENT, assessment_id INTEGER NOT NULL, student_id INTEGER NOT NULL, value REAL NOT NULL, UNIQUE(assessment_id,student_id), FOREIGN KEY(assessment_id) REFERENCES assessments(id) ON DELETE CASCADE, FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE calendar_events(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, title TEXT NOT NULL, date TEXT NOT NULL, type TEXT NOT NULL, description TEXT, time TEXT, school TEXT, completed INTEGER NOT NULL DEFAULT 0, classroom_id INTEGER, subject TEXT, assessment_id INTEGER, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE SET NULL, FOREIGN KEY(assessment_id) REFERENCES assessments(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE materials(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, title TEXT NOT NULL, description TEXT, type TEXT NOT NULL, url TEXT, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE planning(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, title TEXT NOT NULL, content TEXT NOT NULL, date TEXT, classroom_id INTEGER, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE SET NULL)');
        await txn.execute('CREATE TABLE wellness_checkins(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, date TEXT NOT NULL, mood TEXT NOT NULL, note TEXT, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE favorites(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, type TEXT NOT NULL, external_id TEXT NOT NULL, title TEXT NOT NULL, url TEXT, thumbnail TEXT, UNIQUE(professor_id,type,external_id), FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE history(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, type TEXT NOT NULL, external_id TEXT NOT NULL, title TEXT NOT NULL, url TEXT, accessed_at TEXT NOT NULL, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute("CREATE TABLE attendance_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, date TEXT NOT NULL, subject TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, UNIQUE(classroom_id,date,subject), FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)");
        await txn.execute("CREATE TABLE attendance_records(id INTEGER PRIMARY KEY AUTOINCREMENT, session_id INTEGER NOT NULL, student_id INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'present', note TEXT, UNIQUE(session_id,student_id), FOREIGN KEY(session_id) REFERENCES attendance_sessions(id) ON DELETE CASCADE, FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE)");
        await txn.execute('CREATE TABLE notifications(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, title TEXT NOT NULL, body TEXT NOT NULL, date TEXT NOT NULL, read INTEGER NOT NULL DEFAULT 0, FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await txn.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await txn.execute('CREATE INDEX idx_students_classroom ON students(classroom_id)');
        await txn.execute('CREATE INDEX idx_attendance_student_date ON attendances(student_id,date)');
        await txn.execute('CREATE INDEX idx_events_date ON calendar_events(date)');
        await txn.execute('CREATE INDEX idx_calendar_professor_date ON calendar_events(professor_id,date)');
        await txn.execute('CREATE INDEX idx_schools_professor ON schools(professor_id)');
        await txn.execute('CREATE INDEX idx_classrooms_school ON classrooms(school_id)');
        await txn.execute('CREATE INDEX idx_students_classroom_active ON students(classroom_id, active)');
        await txn.execute('CREATE INDEX idx_sessions_class_date_subject ON attendance_sessions(classroom_id, date, subject)');
        await txn.execute('CREATE INDEX idx_records_session_student ON attendance_records(session_id, student_id)');
        await txn.execute('CREATE INDEX idx_attendances_class_date ON attendances(classroom_id, date)');
      });
    }, onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute('ALTER TABLE professors ADD COLUMN municipality TEXT');
        await db.execute('ALTER TABLE professors ADD COLUMN state TEXT');
        await db.execute('ALTER TABLE professors ADD COLUMN city TEXT');
        await db.execute('ALTER TABLE professors ADD COLUMN school_name TEXT');
        await db.execute('ALTER TABLE professors ADD COLUMN number_of_classes INTEGER NOT NULL DEFAULT 0');
        await db.execute('ALTER TABLE professors ADD COLUMN years TEXT');
        await db.execute('ALTER TABLE professors ADD COLUMN subjects TEXT');
      }
      if (oldVersion < 3) {
        await db.execute('ALTER TABLE calendar_events ADD COLUMN time TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN school TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN completed INTEGER NOT NULL DEFAULT 0');
        await db.execute("UPDATE attendances SET status=CASE WHEN present=1 THEN 'present' ELSE 'absent' END WHERE status='present' AND present=0");
      }
      if (oldVersion < 4) {
        await db.execute('ALTER TABLE schools ADD COLUMN cep TEXT');
        await db.execute('ALTER TABLE schools ADD COLUMN address TEXT');
        await db.execute('ALTER TABLE schools ADD COLUMN neighborhood TEXT');
        await db.execute('ALTER TABLE schools ADD COLUMN complement TEXT');
      }
      if (oldVersion < 5) {
        // Migração aditiva: não apaga tabelas nem dados existentes.
        await db.execute('ALTER TABLE classrooms ADD COLUMN days_of_week TEXT');
        await db.execute('ALTER TABLE classrooms ADD COLUMN start_time TEXT');
        await db.execute('ALTER TABLE classrooms ADD COLUMN end_time TEXT');
        await db.execute('ALTER TABLE classrooms ADD COLUMN school_year TEXT');
        await db.execute('ALTER TABLE classrooms ADD COLUMN teacher_name TEXT');
        await db.execute('ALTER TABLE classrooms ADD COLUMN active INTEGER NOT NULL DEFAULT 1');
        await db.execute('ALTER TABLE students ADD COLUMN active INTEGER NOT NULL DEFAULT 1');
        await db.execute("ALTER TABLE attendances ADD COLUMN status TEXT NOT NULL DEFAULT \'present\'");
        await db.execute('ALTER TABLE attendances ADD COLUMN subject TEXT');
        await db.execute('ALTER TABLE attendances ADD COLUMN classroom_id INTEGER');
        await db.execute('ALTER TABLE assessments ADD COLUMN criteria TEXT');
        await db.execute('ALTER TABLE assessments ADD COLUMN max_value REAL NOT NULL DEFAULT 10');
        await db.execute("ALTER TABLE assessments ADD COLUMN assessment_type TEXT NOT NULL DEFAULT \'atividade\'");
        await db.execute('ALTER TABLE assessments ADD COLUMN subject TEXT');
        await db.execute('ALTER TABLE assessments ADD COLUMN period TEXT');
        await db.execute('ALTER TABLE assessments ADD COLUMN notes TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN classroom_id INTEGER');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN subject TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN assessment_id INTEGER');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_class_date ON attendances(classroom_id,date)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_assessment_class_date ON assessments(classroom_id,date)');
      }
      if (oldVersion < 6) {
        await db.execute("CREATE TABLE attendance_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, date TEXT NOT NULL, subject TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, UNIQUE(classroom_id,date,subject), FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)");
        await db.execute("CREATE TABLE attendance_records(id INTEGER PRIMARY KEY AUTOINCREMENT, session_id INTEGER NOT NULL, student_id INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'present', note TEXT, UNIQUE(session_id,student_id), FOREIGN KEY(session_id) REFERENCES attendance_sessions(id) ON DELETE CASCADE, FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE)");
        await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_session ON attendance_records(session_id)');
      }
      if (oldVersion >= 3 && oldVersion < 7) {
        // Corrige bancos antigos sem remover registros existentes; versões anteriores a 3 já criam estas colunas na migração inicial.
        await db.execute('ALTER TABLE calendar_events ADD COLUMN time TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN school TEXT');
        await db.execute('ALTER TABLE calendar_events ADD COLUMN completed INTEGER NOT NULL DEFAULT 0');
      }
      if (oldVersion < 7) {
        await db.execute("UPDATE attendances SET status=CASE WHEN present=1 THEN 'present' ELSE 'absent' END WHERE status='present' AND present=0");
      }
      if (oldVersion < 8) {
        await db.execute('CREATE TABLE classroom_schedules(id INTEGER PRIMARY KEY AUTOINCREMENT, classroom_id INTEGER NOT NULL, day_of_week TEXT NOT NULL, start_time TEXT NOT NULL, end_time TEXT NOT NULL, FOREIGN KEY(classroom_id) REFERENCES classrooms(id) ON DELETE CASCADE)');
        await db.execute('CREATE INDEX idx_classroom_schedules_classroom ON classroom_schedules(classroom_id)');
        // Migra os horários antigos sem perder os dados já cadastrados.
        await db.execute("INSERT INTO classroom_schedules(classroom_id, day_of_week, start_time, end_time) SELECT id, days_of_week, start_time, end_time FROM classrooms WHERE COALESCE(days_of_week,'')<>'' AND COALESCE(start_time,'')<>'' AND COALESCE(end_time,'')<>''");
      }
      if (oldVersion < 9) {
        // Índices para as consultas mais frequentes sem alterar/remover dados existentes.
        await db.execute('CREATE INDEX IF NOT EXISTS idx_schools_professor ON schools(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_classrooms_school ON classrooms(school_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_students_classroom_active ON students(classroom_id, active)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_sessions_class_date_subject ON attendance_sessions(classroom_id, date, subject)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_records_session_student ON attendance_records(session_id, student_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_attendances_class_date ON attendances(classroom_id, date)');
        // Recupera o vínculo da turma nos registros legados que foram gravados sem classroom_id.
        await db.execute('UPDATE attendances SET classroom_id=(SELECT classroom_id FROM students WHERE students.id=attendances.student_id) WHERE classroom_id IS NULL');
        // Garante que os registros de presença legados reflitam o status textual.
        await db.execute("UPDATE attendances SET present=CASE WHEN status='present' THEN 1 ELSE 0 END");
      }
      if (oldVersion < 10) {
        await db.execute('ALTER TABLE calendar_events ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        await db.execute('''UPDATE calendar_events SET professor_id=(SELECT sc.professor_id FROM classrooms c JOIN schools sc ON sc.id=c.school_id WHERE c.id=calendar_events.classroom_id LIMIT 1) WHERE classroom_id IS NOT NULL''');
        await db.execute('''UPDATE calendar_events SET professor_id=(SELECT sc.professor_id FROM assessments a JOIN classrooms c ON c.id=a.classroom_id JOIN schools sc ON sc.id=c.school_id WHERE a.id=calendar_events.assessment_id LIMIT 1) WHERE professor_id IS NULL AND assessment_id IS NOT NULL''');
        // Instalações antigas com apenas uma conta podem manter também tarefas avulsas.
        await db.execute('''UPDATE calendar_events SET professor_id=(SELECT id FROM professors ORDER BY id LIMIT 1) WHERE professor_id IS NULL AND classroom_id IS NULL AND assessment_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_calendar_professor_date ON calendar_events(professor_id,date)');
      }
      if (oldVersion < 11) {
        // Dados pessoais passam a ter proprietário. Registros antigos sem dono só
        // são associados automaticamente quando existe exatamente uma conta.
        await db.execute('ALTER TABLE materials ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        await db.execute('ALTER TABLE planning ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        await db.execute('ALTER TABLE wellness_checkins ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        await db.execute('ALTER TABLE history ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        await db.execute('ALTER TABLE notifications ADD COLUMN professor_id INTEGER REFERENCES professors(id) ON DELETE CASCADE');
        // Reconstrói favoritos para permitir o mesmo favorito em contas diferentes.
        await db.execute('ALTER TABLE favorites RENAME TO favorites_old');
        await db.execute('CREATE TABLE favorites(id INTEGER PRIMARY KEY AUTOINCREMENT, professor_id INTEGER, type TEXT NOT NULL, external_id TEXT NOT NULL, title TEXT NOT NULL, url TEXT, thumbnail TEXT, UNIQUE(professor_id,type,external_id), FOREIGN KEY(professor_id) REFERENCES professors(id) ON DELETE CASCADE)');
        await db.execute('INSERT INTO favorites(id,type,external_id,title,url,thumbnail) SELECT id,type,external_id,title,url,thumbnail FROM favorites_old');
        await db.execute('DROP TABLE favorites_old');
        await db.execute('''UPDATE materials SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('''UPDATE planning SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('''UPDATE wellness_checkins SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('''UPDATE history SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('''UPDATE notifications SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('''UPDATE favorites SET professor_id=(SELECT id FROM professors LIMIT 1) WHERE professor_id IS NULL AND (SELECT COUNT(*) FROM professors)=1''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_materials_professor ON materials(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_planning_professor ON planning(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_wellness_professor ON wellness_checkins(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_favorites_professor ON favorites(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_history_professor ON history(professor_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_notifications_professor ON notifications(professor_id)');
      }
    });
  }
}
