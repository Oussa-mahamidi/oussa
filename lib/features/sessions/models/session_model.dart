class SessionAttachment {
  final int? id;
  final int? sessionId;
  final String filePath;
  final String caption;
  final int sortOrder;
  final String createdAt;

  const SessionAttachment({
    this.id,
    this.sessionId,
    required this.filePath,
    this.caption = '',
    this.sortOrder = 0,
    required this.createdAt,
  });

  factory SessionAttachment.fromMap(Map<String, dynamic> map) {
    return SessionAttachment(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int?,
      filePath: map['file_path'] as String,
      caption: map['caption'] as String? ?? '',
      sortOrder: map['sort_order'] as int? ?? 0,
      createdAt: map['created_at'] as String,
    );
  }
}

class SessionModel {
  final int? id;
  final int classId;
  final String? className;
  final String subjectName;
  final String learningUnit;
  final String knowledgeResource;
  final String sessionDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final int presentCount;
  final int absentCount;
  final String activityText;
  final String summaryText;
  final String exampleText;
  final String applicationText;
  final String teacherNotes;
  final String createdAt;
  final String updatedAt;
  final List<SessionAttachment> attachments;

  const SessionModel({
    this.id,
    required this.classId,
    this.className,
    required this.subjectName,
    required this.learningUnit,
    required this.knowledgeResource,
    required this.sessionDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.presentCount = 0,
    this.absentCount = 0,
    this.activityText = '',
    this.summaryText = '',
    this.exampleText = '',
    this.applicationText = '',
    this.teacherNotes = '',
    required this.createdAt,
    required this.updatedAt,
    this.attachments = const [],
  });

  factory SessionModel.fromMap(Map<String, dynamic> map, {List<SessionAttachment> attachments = const []}) {
    return SessionModel(
      id: map['id'] as int?,
      classId: map['class_id'] as int,
      className: map['class_name'] as String?,
      subjectName: map['subject_name'] as String? ?? '',
      learningUnit: map['learning_unit'] as String? ?? '',
      knowledgeResource: map['knowledge_resource'] as String? ?? '',
      sessionDate: map['session_date'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      durationMinutes: map['duration_minutes'] as int? ?? 60,
      presentCount: map['present_count'] as int? ?? 0,
      absentCount: map['absent_count'] as int? ?? 0,
      activityText: map['activity_text'] as String? ?? '',
      summaryText: map['summary_text'] as String? ?? '',
      exampleText: map['example_text'] as String? ?? '',
      applicationText: map['application_text'] as String? ?? '',
      teacherNotes: map['teacher_notes'] as String? ?? '',
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      attachments: attachments,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'class_id': classId,
      'subject_name': subjectName,
      'learning_unit': learningUnit,
      'knowledge_resource': knowledgeResource,
      'session_date': sessionDate,
      'start_time': startTime,
      'end_time': endTime,
      'duration_minutes': durationMinutes,
      'present_count': presentCount,
      'absent_count': absentCount,
      'activity_text': activityText,
      'summary_text': summaryText,
      'example_text': exampleText,
      'application_text': applicationText,
      'teacher_notes': teacherNotes,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
