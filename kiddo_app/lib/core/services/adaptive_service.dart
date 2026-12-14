import 'package:dio/dio.dart';
import 'package:kiddo_app/core/models/adaptive_models.dart';
import 'package:kiddo_app/core/services/api_service.dart';

/// Client for Express `/api/adaptive/*` endpoints.
/// Communicates exclusively with Express using the authenticated Dio client.
class AdaptiveService {
  static final AdaptiveService _instance = AdaptiveService._internal();
  factory AdaptiveService() => _instance;
  AdaptiveService._internal();

  final ApiService _api = ApiService();

  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.error?.toString() ?? fallback;
  }

  Future<List<AdaptiveSubject>> getSubjects() async {
    try {
      final res = await _api.get('/adaptive/subjects');
      final data = res.data as Map<String, dynamic>;
      final list = (data['subjects'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveSubject.fromJson)
          .toList();
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to load adaptive subjects'));
    }
  }

  Future<List<AdaptiveTopic>> getTopics(String subjectCode) async {
    try {
      final res = await _api.get(
        '/adaptive/topics',
        queryParams: {'subjectCode': subjectCode},
      );
      final data = res.data as Map<String, dynamic>;
      final list = (data['topics'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(AdaptiveTopic.fromJson)
          .toList();
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to load topics'));
    }
  }

  Future<AdaptiveSession> startSession({
    required String subjectCode,
    required String topicCode,
  }) async {
    try {
      final res = await _api.post(
        '/adaptive/sessions',
        data: {
          'subjectCode': subjectCode,
          'topicCode': topicCode,
        },
      );
      final data = res.data as Map<String, dynamic>;
      return AdaptiveSession.fromJson(
        (data['session'] as Map<String, dynamic>?) ?? const {},
      );
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to start adaptive session'));
    }
  }

  Future<NextQuestionResult> getNextQuestion(String sessionId) async {
    try {
      final res = await _api.get('/adaptive/sessions/$sessionId/next-question');
      return NextQuestionResult.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to fetch next question'));
    }
  }

  Future<AdaptiveHintResult> getHint(
    int questionDbId, {
    int hintIndex = 0,
  }) async {
    try {
      final res = await _api.get(
        '/adaptive/questions/$questionDbId/hint',
        queryParams: {'hintIndex': hintIndex},
      );
      return AdaptiveHintResult.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to load hint'));
    }
  }

  Future<AttemptSubmitResult> submitAttempt({
    required String sessionId,
    required int questionDbId,
    required String submissionId,
    required String selectedOptionId,
    int hintsUsed = 0,
    int? timeTakenSeconds,
  }) async {
    try {
      final res = await _api.post(
        '/adaptive/attempts',
        data: {
          'sessionId': sessionId,
          'questionDbId': questionDbId,
          'submissionId': submissionId,
          'selectedOptionId': selectedOptionId,
          'hintsUsed': hintsUsed,
          if (timeTakenSeconds != null) 'timeTakenSeconds': timeTakenSeconds,
        },
      );
      final data = res.data as Map<String, dynamic>;
      return AttemptSubmitResult.fromJson(
        (data['attempt'] as Map<String, dynamic>?) ?? const {},
      );
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to submit answer'));
    }
  }

  Future<AdaptiveProgressData> getProgress() async {
    try {
      final res = await _api.get('/adaptive/progress');
      return AdaptiveProgressData.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_extractMessage(e, 'Failed to load adaptive progress'));
    }
  }
}
