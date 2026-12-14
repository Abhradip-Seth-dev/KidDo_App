class AdaptiveSubject {
  final int id;
  final String code;
  final String name;
  final String gradeClass;

  const AdaptiveSubject({
    required this.id,
    required this.code,
    required this.name,
    required this.gradeClass,
  });

  factory AdaptiveSubject.fromJson(Map<String, dynamic> json) {
    return AdaptiveSubject(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      gradeClass: json['grade_class']?.toString() ?? 'Class 3',
    );
  }
}

class AdaptiveTopic {
  final int id;
  final String code;
  final String name;
  final int unitNumber;
  final String gradeClass;
  final String subjectCode;

  const AdaptiveTopic({
    required this.id,
    required this.code,
    required this.name,
    required this.unitNumber,
    required this.gradeClass,
    required this.subjectCode,
  });

  factory AdaptiveTopic.fromJson(Map<String, dynamic> json) {
    return AdaptiveTopic(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      unitNumber: (json['unit_number'] as num?)?.toInt() ?? 1,
      gradeClass: json['grade_class']?.toString() ?? 'Class 3',
      subjectCode: json['subject_code']?.toString() ?? '',
    );
  }
}

class AdaptiveSession {
  final String sessionId;
  final int subjectScore;
  final double overallScore;
  final double? topicMastery;
  final String masteryLabel;
  final String currentDifficulty;
  final String subjectCode;
  final String topicCode;

  const AdaptiveSession({
    required this.sessionId,
    required this.subjectScore,
    required this.overallScore,
    required this.topicMastery,
    required this.masteryLabel,
    required this.currentDifficulty,
    required this.subjectCode,
    required this.topicCode,
  });

  factory AdaptiveSession.fromJson(Map<String, dynamic> json) {
    return AdaptiveSession(
      sessionId: json['sessionId']?.toString() ?? '',
      subjectScore: (json['subjectScore'] as num?)?.toInt() ?? 100,
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 100.0,
      topicMastery: (json['topicMastery'] as num?)?.toDouble(),
      masteryLabel: json['masteryLabel']?.toString() ?? 'not_enough_data',
      currentDifficulty: json['currentDifficulty']?.toString() ?? 'beginner',
      subjectCode: json['subjectCode']?.toString() ?? '',
      topicCode: json['topicCode']?.toString() ?? '',
    );
  }
}

class AdaptiveQuestionOption {
  final String optionId;
  final String text;

  const AdaptiveQuestionOption({
    required this.optionId,
    required this.text,
  });

  factory AdaptiveQuestionOption.fromJson(Map<String, dynamic> json) {
    return AdaptiveQuestionOption(
      optionId: json['option_id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
    );
  }
}

class AdaptiveQuestion {
  final String questionId;
  final int questionDbId;
  final String gradeClass;
  final String subject;
  final String topic;
  final String difficulty;
  final String questionType;
  final String question;
  final List<AdaptiveQuestionOption> options;
  final String? mediaUrl;
  final int availableHints;

  const AdaptiveQuestion({
    required this.questionId,
    required this.questionDbId,
    required this.gradeClass,
    required this.subject,
    required this.topic,
    required this.difficulty,
    required this.questionType,
    required this.question,
    required this.options,
    this.mediaUrl,
    required this.availableHints,
  });

  factory AdaptiveQuestion.fromJson(Map<String, dynamic> json) {
    final content = (json['content'] as Map<String, dynamic>?) ?? const {};
    final rawOptions = (content['options'] as List<dynamic>?) ?? const [];
    return AdaptiveQuestion(
      questionId: json['questionId']?.toString() ?? '',
      questionDbId: (json['questionDbId'] as num?)?.toInt() ?? 0,
      gradeClass: json['gradeClass']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      topic: json['topic']?.toString() ?? '',
      difficulty: json['difficulty']?.toString() ?? 'beginner',
      questionType: json['questionType']?.toString() ?? 'multiple_choice',
      question: content['question']?.toString() ?? '',
      options: rawOptions
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveQuestionOption.fromJson)
          .toList(),
      mediaUrl: content['media_url']?.toString(),
      availableHints: (json['availableHints'] as num?)?.toInt() ?? 0,
    );
  }
}

class NextQuestionResult {
  final bool isPoolExhausted;
  final String? message;
  final AdaptiveQuestion? question;

  const NextQuestionResult({
    required this.isPoolExhausted,
    this.message,
    this.question,
  });

  factory NextQuestionResult.fromJson(Map<String, dynamic> json) {
    final rawQuestion = json['question'];
    return NextQuestionResult(
      isPoolExhausted: json['isPoolExhausted'] == true,
      message: json['message']?.toString(),
      question: rawQuestion is Map<String, dynamic>
          ? AdaptiveQuestion.fromJson(rawQuestion)
          : null,
    );
  }
}

class AdaptiveHintResult {
  final String hint;
  final int hintIndex;
  final int totalHints;

  const AdaptiveHintResult({
    required this.hint,
    required this.hintIndex,
    required this.totalHints,
  });

  factory AdaptiveHintResult.fromJson(Map<String, dynamic> json) {
    return AdaptiveHintResult(
      hint: json['hint']?.toString() ?? 'No hints available.',
      hintIndex: (json['hintIndex'] as num?)?.toInt() ?? 0,
      totalHints: (json['totalHints'] as num?)?.toInt() ?? 0,
    );
  }
}

class AttemptSubmitResult {
  final String attemptId;
  final bool isCorrect;
  final String feedbackMessage;
  final String explanation;
  final int pointsChange;
  final int subjectScore;
  final double overallScore;
  final double? topicMastery;
  final String masteryLabel;
  final String currentDifficulty;
  final String recommendedDifficulty;

  const AttemptSubmitResult({
    required this.attemptId,
    required this.isCorrect,
    required this.feedbackMessage,
    required this.explanation,
    required this.pointsChange,
    required this.subjectScore,
    required this.overallScore,
    required this.topicMastery,
    required this.masteryLabel,
    required this.currentDifficulty,
    required this.recommendedDifficulty,
  });

  factory AttemptSubmitResult.fromJson(Map<String, dynamic> json) {
    final feedback = (json['feedback'] as Map<String, dynamic>?) ?? const {};
    final score = (json['score'] as Map<String, dynamic>?) ?? const {};
    final progress = (json['progress'] as Map<String, dynamic>?) ?? const {};

    return AttemptSubmitResult(
      attemptId: json['attemptId']?.toString() ?? '',
      isCorrect: json['isCorrect'] == true,
      feedbackMessage: feedback['message']?.toString() ?? '',
      explanation: feedback['explanation']?.toString() ?? '',
      pointsChange: (score['pointsChange'] as num?)?.toInt() ?? 0,
      subjectScore: (score['subjectScore'] as num?)?.toInt() ?? 100,
      overallScore: (score['overallScore'] as num?)?.toDouble() ?? 100.0,
      topicMastery: (progress['topicMastery'] as num?)?.toDouble(),
      masteryLabel: progress['masteryLabel']?.toString() ?? 'not_enough_data',
      currentDifficulty: progress['currentDifficulty']?.toString() ?? 'beginner',
      recommendedDifficulty:
          progress['recommendedDifficulty']?.toString() ?? 'beginner',
    );
  }
}

class AdaptiveSubjectProgress {
  final String subjectCode;
  final String subjectName;
  final int score;

  const AdaptiveSubjectProgress({
    required this.subjectCode,
    required this.subjectName,
    required this.score,
  });

  factory AdaptiveSubjectProgress.fromJson(Map<String, dynamic> json) {
    return AdaptiveSubjectProgress(
      subjectCode: json['subject_code']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      score: (json['score'] as num?)?.toInt() ?? 100,
    );
  }
}

class AdaptiveTopicProgress {
  final String topicCode;
  final String topicName;
  final String subjectCode;
  final double? mastery;
  final String masteryLabel;
  final String difficulty;
  final int evidenceCount;

  const AdaptiveTopicProgress({
    required this.topicCode,
    required this.topicName,
    required this.subjectCode,
    required this.mastery,
    required this.masteryLabel,
    required this.difficulty,
    required this.evidenceCount,
  });

  factory AdaptiveTopicProgress.fromJson(Map<String, dynamic> json) {
    return AdaptiveTopicProgress(
      topicCode: json['topic_code']?.toString() ?? '',
      topicName: json['topic_name']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      mastery: (json['mastery'] as num?)?.toDouble(),
      masteryLabel: json['mastery_label']?.toString() ?? 'not_enough_data',
      difficulty: json['difficulty']?.toString() ?? 'beginner',
      evidenceCount: (json['evidence_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdaptiveRecommendation {
  final String subjectCode;
  final String topicCode;
  final String topicName;
  final double? mastery;
  final String masteryLabel;
  final String recommendedDifficulty;

  const AdaptiveRecommendation({
    required this.subjectCode,
    required this.topicCode,
    required this.topicName,
    required this.mastery,
    required this.masteryLabel,
    required this.recommendedDifficulty,
  });

  factory AdaptiveRecommendation.fromJson(Map<String, dynamic> json) {
    return AdaptiveRecommendation(
      subjectCode: json['subjectCode']?.toString() ?? '',
      topicCode: json['topicCode']?.toString() ?? '',
      topicName: json['topicName']?.toString() ?? '',
      mastery: (json['mastery'] as num?)?.toDouble(),
      masteryLabel: json['masteryLabel']?.toString() ?? 'not_enough_data',
      recommendedDifficulty:
          json['recommendedDifficulty']?.toString() ?? 'beginner',
    );
  }
}

class AdaptiveProgressData {
  final String studentId;
  final double overallScore;
  final int activeSubjectCount;
  final List<AdaptiveSubjectProgress> subjects;
  final List<AdaptiveTopicProgress> topics;
  final List<AdaptiveRecommendation> recommendations;

  const AdaptiveProgressData({
    required this.studentId,
    required this.overallScore,
    required this.activeSubjectCount,
    required this.subjects,
    required this.topics,
    required this.recommendations,
  });

  factory AdaptiveProgressData.fromJson(Map<String, dynamic> json) {
    final progress = (json['progress'] as Map<String, dynamic>?) ?? const {};
    final rawSubjects = (progress['subjects'] as List<dynamic>?) ?? const [];
    final rawTopics = (progress['topics'] as List<dynamic>?) ?? const [];
    final rawRecs = (json['recommendations'] as List<dynamic>?) ?? const [];

    return AdaptiveProgressData(
      studentId: progress['studentId']?.toString() ?? '',
      overallScore: (progress['overallScore'] as num?)?.toDouble() ?? 100.0,
      activeSubjectCount:
          (progress['activeSubjectCount'] as num?)?.toInt() ?? 0,
      subjects: rawSubjects
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveSubjectProgress.fromJson)
          .toList(),
      topics: rawTopics
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveTopicProgress.fromJson)
          .toList(),
      recommendations: rawRecs
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveRecommendation.fromJson)
          .toList(),
    );
  }
}
