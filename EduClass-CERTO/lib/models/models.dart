class Professor {
  final int? id;
  final String name, email, passwordHash;
  final String? photoUrl, municipality, state, city, schoolName, years, subjects;
  final int numberOfClasses;
  Professor({this.id, required this.name, required this.email, required this.passwordHash, this.photoUrl, this.municipality, this.state, this.city, this.schoolName, this.numberOfClasses = 0, this.years, this.subjects});
  Map<String, Object?> toMap() => {'id': id, 'name': name, 'email': email, 'password_hash': passwordHash, 'photo_url': photoUrl, 'municipality': municipality, 'state': state, 'city': city, 'school_name': schoolName, 'number_of_classes': numberOfClasses, 'years': years, 'subjects': subjects};
  factory Professor.fromMap(Map<String, Object?> m) => Professor(id: m['id'] as int?, name: m['name'] as String, email: m['email'] as String, passwordHash: m['password_hash'] as String? ?? '', photoUrl: m['photo_url'] as String?, municipality: m['municipality'] as String?, state: m['state'] as String?, city: m['city'] as String?, schoolName: m['school_name'] as String?, numberOfClasses: m['number_of_classes'] as int? ?? 0, years: m['years'] as String?, subjects: m['subjects'] as String?);
}
class School {
  final int? id, professorId;
  final String name, city, state, cep, address, neighborhood, complement;
  School({this.id, this.professorId, required this.name, required this.city, required this.state, this.cep = '', this.address = '', this.neighborhood = '', this.complement = ''});
  Map<String,Object?> toMap()=>{'id':id,'professor_id':professorId,'name':name,'city':city,'state':state,'cep':cep,'address':address,'neighborhood':neighborhood,'complement':complement};
  factory School.fromMap(Map<String,Object?> m)=>School(id:m['id'] as int?,professorId:m['professor_id'] as int?,name:m['name'] as String,city:m['city'] as String? ?? '',state:m['state'] as String? ?? '',cep:m['cep'] as String? ?? '',address:m['address'] as String? ?? '',neighborhood:m['neighborhood'] as String? ?? '',complement:m['complement'] as String? ?? '');
}

class ClassroomSchedule {
  final int? id;
  final int? classroomId;
  final String dayOfWeek;
  final String startTime;
  final String endTime;

  const ClassroomSchedule({this.id, this.classroomId, required this.dayOfWeek, required this.startTime, required this.endTime});

  Map<String, Object?> toMap() => {
    'id': id,
    'classroom_id': classroomId,
    'day_of_week': dayOfWeek,
    'start_time': startTime,
    'end_time': endTime,
  };

  factory ClassroomSchedule.fromMap(Map<String, Object?> map) => ClassroomSchedule(
    id: map['id'] as int?,
    classroomId: map['classroom_id'] as int?,
    dayOfWeek: map['day_of_week'] as String? ?? '',
    startTime: map['start_time'] as String? ?? '',
    endTime: map['end_time'] as String? ?? '',
  );
}

class Classroom {
  final int? id, schoolId;
  final String name, grade, subject;
  final String? daysOfWeek, startTime, endTime, schoolYear, teacherName;
  final bool active;
  final List<ClassroomSchedule> schedules;
  Classroom({this.id, this.schoolId, required this.name, required this.grade, required this.subject, this.daysOfWeek, this.startTime, this.endTime, this.schoolYear, this.teacherName, this.active = true, this.schedules = const []});
  Map<String,Object?> toMap()=>{'id':id,'school_id':schoolId,'name':name,'grade':grade,'subject':subject,'days_of_week':daysOfWeek,'start_time':startTime,'end_time':endTime,'school_year':schoolYear,'teacher_name':teacherName,'active':active?1:0};
  factory Classroom.fromMap(Map<String,Object?> m)=>Classroom(id:m['id'] as int?,schoolId:m['school_id'] as int?,name:m['name'] as String,grade:m['grade'] as String? ?? '',subject:m['subject'] as String? ?? '',daysOfWeek:m['days_of_week'] as String?,startTime:m['start_time'] as String?,endTime:m['end_time'] as String?,schoolYear:m['school_year'] as String?,teacherName:m['teacher_name'] as String?,active:(m['active'] as int? ?? 1)==1);
}
class Student {
  final int? id, classroomId;
  final String name, email;
  final bool active;
  Student({this.id,this.classroomId,required this.name,this.email='',this.active=true});
  Map<String,Object?> toMap()=>{'id':id,'classroom_id':classroomId,'name':name,'email':email,'active':active?1:0};
  factory Student.fromMap(Map<String,Object?> m)=>Student(id:m['id'] as int?,classroomId:m['classroom_id'] as int?,name:m['name'] as String,email:m['email'] as String? ?? '',active:(m['active'] as int? ?? 1)==1);
}
class Attendance {
  final int? id, studentId, classroomId;
  final String date;
  final bool present;
  final String? note, subject;
  final String status;
  Attendance({this.id,required this.studentId,required this.date,required this.present,this.note,this.status='present',this.subject,this.classroomId});
  Map<String,Object?> toMap()=>{'id':id,'student_id':studentId,'date':date,'present':present?1:0,'status':status,'note':note,'subject':subject,'classroom_id':classroomId};
  factory Attendance.fromMap(Map<String,Object?> m)=>Attendance(id:m['id'] as int?,studentId:m['student_id'] as int,date:m['date'] as String,present:(m['present'] as int)==1,note:m['note'] as String?,status:m['status'] as String? ?? ((m['present'] as int)==1?'present':'absent'),subject:m['subject'] as String?,classroomId:m['classroom_id'] as int?);
}
class Assessment {
  final int? id, classroomId;
  final String title, date, description;
  final String? criteria, subject, period, notes;
  final double maxValue;
  final String assessmentType;
  Assessment({this.id,this.classroomId,required this.title,required this.date,this.description='',this.criteria,this.maxValue=10,this.assessmentType='atividade',this.subject,this.period,this.notes});
  Map<String,Object?> toMap()=>{'id':id,'classroom_id':classroomId,'title':title,'date':date,'description':description,'criteria':criteria,'max_value':maxValue,'assessment_type':assessmentType,'subject':subject,'period':period,'notes':notes};
  factory Assessment.fromMap(Map<String,Object?> m)=>Assessment(id:m['id'] as int?,classroomId:m['classroom_id'] as int?,title:m['title'] as String,date:m['date'] as String,description:m['description'] as String? ?? '',criteria:m['criteria'] as String?,maxValue:(m['max_value'] as num?)?.toDouble() ?? 10,assessmentType:m['assessment_type'] as String? ?? 'atividade',subject:m['subject'] as String?,period:m['period'] as String?,notes:m['notes'] as String?);
}
class Grade { final int? id,assessmentId,studentId; final double value; Grade({this.id,required this.assessmentId,required this.studentId,required this.value}); Map<String,Object?> toMap()=>{'id':id,'assessment_id':assessmentId,'student_id':studentId,'value':value}; }
class CalendarEvent {
  final int? id, classroomId, assessmentId;
  final String title,date,type,description,time,school;
  final String? subject;
  final bool completed;
  CalendarEvent({this.id,required this.title,required this.date,required this.type,this.description='',this.time='',this.school='',this.completed=false,this.classroomId,this.subject,this.assessmentId});
  Map<String,Object?> toMap()=>{'id':id,'title':title,'date':date,'type':type,'description':description,'time':time,'school':school,'completed':completed?1:0,'classroom_id':classroomId,'subject':subject,'assessment_id':assessmentId};
  factory CalendarEvent.fromMap(Map<String,Object?> m)=>CalendarEvent(id:m['id'] as int?,title:m['title'] as String,date:m['date'] as String,type:m['type'] as String,description:m['description'] as String? ?? '',time:m['time'] as String? ?? '',school:m['school'] as String? ?? '',completed:(m['completed'] as int? ?? 0)==1,classroomId:m['classroom_id'] as int?,subject:m['subject'] as String?,assessmentId:m['assessment_id'] as int?);
}
class MaterialItem { final int? id; final String title,description,type,url; MaterialItem({this.id,required this.title,this.description='',this.type='material',this.url=''}); Map<String,Object?> toMap()=>{'id':id,'title':title,'description':description,'type':type,'url':url}; factory MaterialItem.fromMap(Map<String,Object?> m)=>MaterialItem(id:m['id'] as int?,title:m['title'] as String,description:m['description'] as String? ?? '',type:m['type'] as String? ?? 'material',url:m['url'] as String? ?? ''); }
class WellnessCheckin { final int? id; final String date,mood,note; WellnessCheckin({this.id,required this.date,required this.mood,this.note=''}); Map<String,Object?> toMap()=>{'id':id,'date':date,'mood':mood,'note':note}; }
class Favorite { final int? id; final String type,externalId,title,url,thumbnail; Favorite({this.id,required this.type,required this.externalId,required this.title,this.url='',this.thumbnail=''}); Map<String,Object?> toMap()=>{'id':id,'type':type,'external_id':externalId,'title':title,'url':url,'thumbnail':thumbnail}; }
