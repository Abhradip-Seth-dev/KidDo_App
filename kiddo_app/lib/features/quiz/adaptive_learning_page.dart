import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kiddo_app/core/models/adaptive_models.dart';
import 'package:kiddo_app/core/providers/adaptive_provider.dart';
import 'package:kiddo_app/core/providers/auth_provider.dart';
import 'package:kiddo_app/core/providers/user_provider.dart';

class AdaptiveLearningPage extends ConsumerStatefulWidget {
  final String? initialSubjectCode;
  final String? initialTopicCode;

  const AdaptiveLearningPage({
    super.key,
    this.initialSubjectCode,
    this.initialTopicCode,
  });

  @override
  ConsumerState<AdaptiveLearningPage> createState() =>
      _AdaptiveLearningPageState();
}

class _AdaptiveLearningPageState extends ConsumerState<AdaptiveLearningPage> {
  String? _selectedSubjectCode;
  List<AdaptiveTopic> _topics = const [];
  bool _loadingTopics = false;
  String? _topicsError;

  // Active session state
  AdaptiveSession? _session;
  bool _startingSession = false;
  String? _sessionError;

  // Question & attempt state
  NextQuestionResult? _nextResult;
  bool _loadingQuestion = false;
  String? _questionError;
  String? _selectedOptionId;
  bool _isSubmitting = false;
  AttemptSubmitResult? _lastAttempt;
  DateTime? _questionShownAt;
  String? _currentSubmissionId;
  int _submissionCounter = 0;

  // Hint state
  int _hintsUsed = 0;
  bool _loadingHint = false;
  String? _hintText;
  String? _hintError;

  @override
  void initState() {
    super.initState();
    if (widget.initialSubjectCode != null &&
        widget.initialSubjectCode!.isNotEmpty) {
      _selectedSubjectCode = widget.initialSubjectCode!.toUpperCase();
      Future.microtask(() async {
        await _loadTopics(_selectedSubjectCode!);
        if (mounted &&
            widget.initialTopicCode != null &&
            widget.initialTopicCode!.isNotEmpty) {
          await _startSession(
            _selectedSubjectCode!,
            widget.initialTopicCode!.toUpperCase(),
          );
        }
      });
    }
  }

  Future<void> _loadTopics(String subjectCode) async {
    setState(() {
      _selectedSubjectCode = subjectCode;
      _loadingTopics = true;
      _topicsError = null;
      _topics = const [];
    });
    try {
      final list = await ref.read(adaptiveServiceProvider).getTopics(subjectCode);
      if (!mounted) return;
      setState(() {
        _topics = list;
        _loadingTopics = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _topicsError = e.toString().replaceFirst('Exception: ', '');
        _loadingTopics = false;
      });
    }
  }

  Future<void> _startSession(String subjectCode, String topicCode) async {
    if (_startingSession) return;
    setState(() {
      _startingSession = true;
      _sessionError = null;
      _lastAttempt = null;
      _nextResult = null;
    });

    try {
      final session = await ref.read(adaptiveServiceProvider).startSession(
            subjectCode: subjectCode,
            topicCode: topicCode,
          );
      if (!mounted) return;
      setState(() {
        _session = session;
        _startingSession = false;
      });
      await _loadNextQuestion();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionError = e.toString().replaceFirst('Exception: ', '');
        _startingSession = false;
      });
    }
  }

  Future<void> _loadNextQuestion() async {
    final session = _session;
    if (session == null) return;

    setState(() {
      _loadingQuestion = true;
      _questionError = null;
      _selectedOptionId = null;
      _lastAttempt = null;
      _hintsUsed = 0;
      _hintText = null;
      _hintError = null;
      _currentSubmissionId = null;
    });

    try {
      final result =
          await ref.read(adaptiveServiceProvider).getNextQuestion(session.sessionId);
      if (!mounted) return;
      _submissionCounter += 1;
      setState(() {
        _nextResult = result;
        _loadingQuestion = false;
        _questionShownAt = DateTime.now();
        _currentSubmissionId =
            '${session.sessionId}_${result.question?.questionDbId ?? 0}_$_submissionCounter';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _questionError = e.toString().replaceFirst('Exception: ', '');
        _loadingQuestion = false;
      });
    }
  }

  Future<void> _fetchHint(AdaptiveQuestion q) async {
    if (_loadingHint || _lastAttempt != null) return;
    setState(() {
      _loadingHint = true;
      _hintError = null;
    });
    try {
      final res = await ref
          .read(adaptiveServiceProvider)
          .getHint(q.questionDbId, hintIndex: _hintsUsed);
      if (!mounted) return;
      setState(() {
        _hintText = res.hint;
        _hintsUsed += 1;
        _loadingHint = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hintError = e.toString().replaceFirst('Exception: ', '');
        _loadingHint = false;
      });
    }
  }

  Future<void> _submitAnswer(AdaptiveQuestion q) async {
    final session = _session;
    final optionId = _selectedOptionId;
    final submissionId = _currentSubmissionId;
    if (session == null ||
        optionId == null ||
        submissionId == null ||
        _isSubmitting ||
        _lastAttempt != null) {
      return;
    }

    final elapsed = _questionShownAt != null
        ? DateTime.now().difference(_questionShownAt!).inSeconds
        : 0;

    setState(() {
      _isSubmitting = true;
      _questionError = null;
    });

    try {
      final result = await ref.read(adaptiveServiceProvider).submitAttempt(
            sessionId: session.sessionId,
            questionDbId: q.questionDbId,
            submissionId: submissionId,
            selectedOptionId: optionId,
            hintsUsed: _hintsUsed,
            timeTakenSeconds: elapsed < 0 ? 0 : elapsed,
          );
      if (!mounted) return;

      setState(() {
        _lastAttempt = result;
        _isSubmitting = false;
        _session = AdaptiveSession(
          sessionId: session.sessionId,
          subjectScore: result.subjectScore,
          overallScore: result.overallScore,
          topicMastery: result.topicMastery,
          masteryLabel: result.masteryLabel,
          currentDifficulty: result.currentDifficulty,
          subjectCode: session.subjectCode,
          topicCode: session.topicCode,
        );
      });

      ref.invalidate(adaptiveProgressProvider);
      ref.invalidate(userProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _questionError = e.toString().replaceFirst('Exception: ', '');
        _isSubmitting = false;
      });
    }
  }

  void _endSession() {
    ref.invalidate(adaptiveProgressProvider);
    setState(() {
      _session = null;
      _nextResult = null;
      _lastAttempt = null;
      _questionError = null;
      _sessionError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    if (authState.status != AuthStatus.authenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Adaptive Learning')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Please sign in to use Adaptive Learning.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          _session == null
              ? 'AI Adaptive Learning'
              : '${_session!.subjectCode} • ${_session!.topicCode}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_session != null)
            TextButton(
              onPressed: _endSession,
              child: const Text('Finish'),
            ),
        ],
      ),
      body: SafeArea(
        child: _session == null ? _buildSelectorView() : _buildSessionView(),
      ),
    );
  }

  Widget _buildSelectorView() {
    final subjectsAsync = ref.watch(adaptiveSubjectsProvider);
    final progressAsync = ref.watch(adaptiveProgressProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adaptiveSubjectsProvider);
        ref.invalidate(adaptiveProgressProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildProgressCard(progressAsync),
          const SizedBox(height: 16),
          const Text(
            '1. Choose a Subject',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          subjectsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => _buildErrorCard(
              err.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.invalidate(adaptiveSubjectsProvider),
            ),
            data: (subjects) {
              if (subjects.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No adaptive subjects available yet.'),
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: subjects.map((s) {
                  final selected = _selectedSubjectCode == s.code;
                  return ChoiceChip(
                    label: Text('${s.name} (${s.code})'),
                    selected: selected,
                    onSelected: (_) => _loadTopics(s.code),
                  );
                }).toList(),
              );
            },
          ),
          if (_selectedSubjectCode != null) ...[
            const SizedBox(height: 20),
            Text(
              '2. Choose a Topic (${_selectedSubjectCode!})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (_sessionError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildErrorCard(_sessionError!),
              ),
            if (_loadingTopics)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_topicsError != null)
              _buildErrorCard(
                _topicsError!,
                onRetry: () => _loadTopics(_selectedSubjectCode!),
              )
            else if (_topics.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No topics found for this subject.'),
                ),
              )
            else
              ..._topics.map(
                (t) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      t.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('Unit ${t.unitNumber} • ${t.code}'),
                    trailing: _startingSession
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow_rounded),
                    onTap: _startingSession
                        ? null
                        : () => _startSession(_selectedSubjectCode!, t.code),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressCard(AsyncValue<AdaptiveProgressData?> progressAsync) {
    return Card(
      color: const Color(0xFFEFF6FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: progressAsync.when(
          loading: () => const Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Loading adaptive mastery...'),
            ],
          ),
          error: (err, _) => Text(
            'Mastery unavailable: ${err.toString().replaceFirst('Exception: ', '')}',
            style: const TextStyle(color: Color(0xFFB91C1C)),
          ),
          data: (data) {
            if (data == null) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overall Adaptive Score: ${data.overallScore.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Active Subjects: ${data.activeSubjectCount} • Tracked Topics: ${data.topics.length}',
                  style: const TextStyle(fontSize: 13),
                ),
                if (data.topics.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: data.topics.take(4).map((t) {
                      final masteryText = t.mastery != null
                          ? '${t.mastery!.toStringAsFixed(0)}%'
                          : t.masteryLabel;
                      return Chip(
                        label: Text(
                          '${t.topicCode}: $masteryText (${t.difficulty})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSessionView() {
    final session = _session!;
    if (_loadingQuestion) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_questionError != null && _nextResult == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _buildErrorCard(_questionError!, onRetry: _loadNextQuestion),
      );
    }

    final result = _nextResult;
    if (result == null) {
      return const Center(child: Text('Preparing your session...'));
    }

    if (result.isPoolExhausted || result.question == null) {
      final isMastered = session.masteryLabel == 'mastered';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isMastered ? 'Topic Mastered!' : 'Question Pool Exhausted',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result.message ??
                        'No more unseen questions are available for this difficulty tier.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Subject Score: ${session.subjectScore} • Mastery: ${session.topicMastery?.toStringAsFixed(0) ?? '--'}% (${session.masteryLabel})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _endSession,
                    child: const Text('Back to Topics'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = result.question!;
    final attempt = _lastAttempt;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(label: Text('Difficulty: ${q.difficulty}')),
            Chip(label: Text('Score: ${session.subjectScore}')),
            Chip(
              label: Text(
                'Mastery: ${session.topicMastery != null ? '${session.topicMastery!.toStringAsFixed(0)}%' : session.masteryLabel}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.questionId,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  q.question,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...q.options.map((opt) {
          final isSelected = _selectedOptionId == opt.optionId;
          Color? tileColor;
          if (attempt != null && isSelected) {
            tileColor = attempt.isCorrect
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2);
          } else if (isSelected) {
            tileColor = const Color(0xFFE0E7FF);
          }

          return Card(
            color: tileColor,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                child: Text(opt.optionId),
              ),
              title: Text(opt.text),
              onTap: (attempt != null || _isSubmitting)
                  ? null
                  : () => setState(() => _selectedOptionId = opt.optionId),
            ),
          );
        }),
        const SizedBox(height: 8),
        if (q.availableHints > 0 && attempt == null)
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _loadingHint ? null : () => _fetchHint(q),
                icon: _loadingHint
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lightbulb_outline),
                label: Text('Hint ($_hintsUsed used)'),
              ),
            ],
          ),
        if (_hintText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Card(
              color: const Color(0xFFFEF9C3),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Hint: $_hintText'),
              ),
            ),
          ),
        if (_hintError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _buildErrorCard(_hintError!),
          ),
        if (_questionError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _buildErrorCard(_questionError!),
          ),
        if (attempt != null) ...[
          const SizedBox(height: 12),
          Card(
            color: attempt.isCorrect
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${attempt.feedbackMessage} (${attempt.pointsChange >= 0 ? '+${attempt.pointsChange}' : attempt.pointsChange} pts)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (attempt.explanation.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(attempt.explanation),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Mastery: ${attempt.topicMastery?.toStringAsFixed(0) ?? '--'}% (${attempt.masteryLabel}) • Next Difficulty: ${attempt.recommendedDifficulty}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (attempt == null)
          ElevatedButton(
            onPressed: (_selectedOptionId == null || _isSubmitting)
                ? null
                : () => _submitAnswer(q),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit Answer'),
          )
        else
          ElevatedButton(
            onPressed: _loadNextQuestion,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Next Recommended Question'),
          ),
      ],
    );
  }

  Widget _buildErrorCard(String message, {VoidCallback? onRetry}) {
    return Card(
      color: const Color(0xFFFEE2E2),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Color(0xFFB91C1C)),
              ),
            ),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
