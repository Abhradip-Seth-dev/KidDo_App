const express = require('express');
const { body, param, query } = require('express-validator');
const { protect } = require('../middleware/auth.middleware');
const adaptiveController = require('../controllers/adaptive.controller');

const router = express.Router();

// All adaptive endpoints require an authenticated user JWT;
// studentId is always derived from req.user.id.
router.use(protect);

// GET /api/adaptive/health
router.get('/health', adaptiveController.getHealth);

// GET /api/adaptive/subjects
router.get('/subjects', adaptiveController.getSubjects);

// GET /api/adaptive/topics?subjectCode=MATH
router.get(
  '/topics',
  [
    query('subjectCode')
      .trim()
      .notEmpty()
      .withMessage('subjectCode query parameter is required'),
  ],
  adaptiveController.getTopics
);

// POST /api/adaptive/sessions
router.post(
  '/sessions',
  [
    body('subjectCode').trim().notEmpty().withMessage('subjectCode is required'),
    body('topicCode').trim().notEmpty().withMessage('topicCode is required'),
  ],
  adaptiveController.startSession
);

// GET /api/adaptive/sessions/:sessionId/next-question
router.get(
  '/sessions/:sessionId/next-question',
  [
    param('sessionId').trim().notEmpty().withMessage('sessionId is required'),
  ],
  adaptiveController.getNextQuestion
);

// GET /api/adaptive/questions/:questionDbId/hint
router.get(
  '/questions/:questionDbId/hint',
  [
    param('questionDbId').isInt({ min: 1 }).withMessage('Valid questionDbId is required'),
    query('hintIndex').optional().isInt({ min: 0 }).withMessage('hintIndex must be >= 0'),
  ],
  adaptiveController.getQuestionHint
);

// POST /api/adaptive/attempts
router.post(
  '/attempts',
  [
    body('sessionId').trim().notEmpty().withMessage('sessionId is required'),
    body('questionDbId').isInt({ min: 1 }).withMessage('Valid questionDbId is required'),
    body('submissionId').trim().notEmpty().withMessage('submissionId is required'),
    body('hintsUsed').optional().isInt({ min: 0 }).withMessage('hintsUsed must be >= 0'),
    body('timeTakenSeconds')
      .optional({ nullable: true })
      .isInt({ min: 0 })
      .withMessage('timeTakenSeconds must be >= 0'),
  ],
  adaptiveController.submitAttempt
);

// GET /api/adaptive/progress
router.get('/progress', adaptiveController.getProgress);

module.exports = router;
