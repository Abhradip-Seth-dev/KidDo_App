const { validationResult } = require('express-validator');
const { prisma } = require('../prisma');
const aiEngine = require('../services/aiEngineGateway.service');

const handleValidation = (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    res.status(400).json({ success: false, errors: errors.array() });
    return false;
  }
  return true;
};

// ── GET /api/adaptive/health ───────────────────────────────────────────────────
exports.getHealth = async (req, res, next) => {
  try {
    const health = await aiEngine.checkHealth();
    res.status(200).json({
      success: true,
      aiEngine: health,
    });
  } catch (err) {
    next(err);
  }
};

// ── GET /api/adaptive/subjects ─────────────────────────────────────────────────
exports.getSubjects = async (req, res, next) => {
  try {
    const subjects = await aiEngine.getSubjects();
    res.status(200).json({
      success: true,
      subjects,
    });
  } catch (err) {
    next(err);
  }
};

// ── GET /api/adaptive/topics?subjectCode=MATH ──────────────────────────────────
exports.getTopics = async (req, res, next) => {
  if (!handleValidation(req, res)) return;
  try {
    const { subjectCode } = req.query;
    const topics = await aiEngine.getTopics(subjectCode.trim().toUpperCase());
    res.status(200).json({
      success: true,
      subjectCode: subjectCode.trim().toUpperCase(),
      topics,
    });
  } catch (err) {
    next(err);
  }
};

// ── POST /api/adaptive/sessions ────────────────────────────────────────────────
exports.startSession = async (req, res, next) => {
  if (!handleValidation(req, res)) return;
  try {
    const studentId = req.user.id || req.user._id;
    const subjectCode = req.body.subjectCode.trim().toUpperCase();
    const topicCode = req.body.topicCode.trim().toUpperCase();

    const session = await aiEngine.startSession({
      studentId,
      subjectCode,
      topicCode,
    });

    res.status(201).json({
      success: true,
      session: {
        sessionId: session.session_id,
        subjectScore: session.subject_score,
        overallScore: session.overall_score,
        topicMastery: session.topic_mastery,
        masteryLabel: session.mastery_label,
        currentDifficulty: session.current_difficulty,
        subjectCode: session.subject_code,
        topicCode: session.topic_code,
      },
    });
  } catch (err) {
    next(err);
  }
};

// ── GET /api/adaptive/sessions/:sessionId/next-question ────────────────────────
exports.getNextQuestion = async (req, res, next) => {
  if (!handleValidation(req, res)) return;
  try {
    const { sessionId } = req.params;
    const result = await aiEngine.getNextQuestion(sessionId);

    if (result?.isPoolExhausted) {
      return res.status(200).json({
        success: true,
        isPoolExhausted: true,
        message: result.message,
        question: null,
      });
    }

    res.status(200).json({
      success: true,
      isPoolExhausted: false,
      question: {
        questionId: result.question_id,
        questionDbId: result.question_db_id,
        gradeClass: result.grade_class,
        subject: result.subject,
        topic: result.topic,
        difficulty: result.difficulty,
        questionType: result.question_type,
        content: result.content,
        availableHints: result.available_hints,
      },
    });
  } catch (err) {
    next(err);
  }
};

// ── GET /api/adaptive/questions/:questionDbId/hint ─────────────────────────────
exports.getQuestionHint = async (req, res, next) => {
  if (!handleValidation(req, res)) return;
  try {
    const questionDbId = parseInt(req.params.questionDbId, 10);
    const hintIndex = req.query.hintIndex !== undefined
      ? parseInt(req.query.hintIndex, 10)
      : 0;

    const hintData = await aiEngine.getQuestionHint(questionDbId, hintIndex);
    res.status(200).json({
      success: true,
      hint: hintData.hint,
      hintIndex: hintData.hint_index,
      totalHints: hintData.total_hints ?? 0,
    });
  } catch (err) {
    next(err);
  }
};

// ── POST /api/adaptive/attempts ────────────────────────────────────────────────
exports.submitAttempt = async (req, res, next) => {
  if (!handleValidation(req, res)) return;
  try {
    const studentId = req.user.id || req.user._id;
    const {
      sessionId,
      questionDbId,
      submissionId,
      selectedAnswer,
      selectedOptionId,
      hintsUsed = 0,
      timeTakenSeconds = null,
    } = req.body;

    const optionId = (
      selectedOptionId ||
      (typeof selectedAnswer === 'object' ? selectedAnswer?.option_id : selectedAnswer) ||
      ''
    ).toString().trim();

    if (!optionId) {
      return res.status(400).json({
        success: false,
        message: 'selectedOptionId or selectedAnswer.option_id is required',
      });
    }

    const aiResult = await aiEngine.submitAttempt({
      sessionId,
      questionDbId: parseInt(questionDbId, 10),
      submissionId,
      selectedOptionId: optionId,
      hintsUsed: parseInt(hintsUsed, 10) || 0,
      timeTakenSeconds: timeTakenSeconds !== null ? parseInt(timeTakenSeconds, 10) : null,
    });

    // Award gamification IQ & coins only on new correct submissions (points_change > 0)
    if (aiResult.is_correct && (aiResult.score?.points_change || 0) > 0) {
      await prisma.user.update({
        where: { id: studentId },
        data: {
          coins: { increment: 2 },
          iq: { increment: aiResult.score.points_change },
        },
      });
    }

    res.status(200).json({
      success: true,
      attempt: {
        attemptId: aiResult.attempt_id,
        isCorrect: aiResult.is_correct,
        feedback: aiResult.feedback,
        score: {
          pointsChange: aiResult.score?.points_change,
          subjectScore: aiResult.score?.subject_score,
          overallScore: aiResult.score?.overall_score,
        },
        progress: {
          topicMastery: aiResult.progress?.topic_mastery,
          masteryLabel: aiResult.progress?.mastery_label,
          currentDifficulty: aiResult.progress?.current_difficulty,
          recommendedDifficulty: aiResult.progress?.recommended_difficulty,
        },
      },
    });
  } catch (err) {
    next(err);
  }
};

// ── GET /api/adaptive/progress ─────────────────────────────────────────────────
exports.getProgress = async (req, res, next) => {
  try {
    const studentId = req.user.id || req.user._id;
    const progress = await aiEngine.getStudentProgress(studentId);

    const topics = Array.isArray(progress.topics) ? progress.topics : [];
    const recommendations = topics
      .filter((t) => t.mastery_label === 'needs_practice' || t.mastery_label === 'developing')
      .sort((a, b) => (a.mastery ?? 0) - (b.mastery ?? 0))
      .slice(0, 5)
      .map((t) => ({
        subjectCode: t.subject_code,
        topicCode: t.topic_code,
        topicName: t.topic_name,
        mastery: t.mastery,
        masteryLabel: t.mastery_label,
        recommendedDifficulty: t.difficulty,
      }));

    res.status(200).json({
      success: true,
      progress: {
        studentId: progress.student_id,
        overallScore: progress.overall_score,
        activeSubjectCount: progress.active_subject_count,
        subjects: progress.subjects,
        topics,
      },
      recommendations,
    });
  } catch (err) {
    next(err);
  }
};
