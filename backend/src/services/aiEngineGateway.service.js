/**
 * AI Engine Gateway Service
 * Server-to-server HTTP client from Express to the Python FastAPI AI Engine.
 */

const DEFAULT_TIMEOUT_MS = 5000;

class AiEngineError extends Error {
  constructor(message, statusCode = 503) {
    super(message);
    this.name = 'AiEngineError';
    this.statusCode = statusCode;
  }
}

class AiEngineGateway {
  get baseUrl() {
    return (process.env.AI_ENGINE_URL || 'http://localhost:8000').replace(/\/+$/, '');
  }

  get internalApiKey() {
    return (process.env.AI_INTERNAL_API_KEY || '').trim();
  }

  get timeoutMs() {
    const parsed = parseInt(process.env.AI_ENGINE_TIMEOUT_MS || '', 10);
    return Number.isFinite(parsed) && parsed > 0 ? parsed : DEFAULT_TIMEOUT_MS;
  }

  async _request(path, { method = 'GET', body, requireAuth = true } = {}) {
    if (requireAuth && !this.internalApiKey) {
      throw new AiEngineError('AI engine internal API key is not configured', 503);
    }

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), this.timeoutMs);

    const headers = {
      Accept: 'application/json',
    };
    if (body !== undefined) {
      headers['Content-Type'] = 'application/json';
    }
    if (requireAuth) {
      headers['X-Internal-API-Key'] = this.internalApiKey;
    }

    try {
      const response = await fetch(`${this.baseUrl}${path}`, {
        method,
        headers,
        body: body !== undefined ? JSON.stringify(body) : undefined,
        signal: controller.signal,
      });

      const contentType = response.headers.get('content-type') || '';
      const payload = contentType.includes('application/json')
        ? await response.json().catch(() => null)
        : null;

      if (!response.ok) {
        if (response.status === 404 && payload?.detail === 'pool_exhausted') {
          return {
            isPoolExhausted: true,
            message: 'No more unseen questions available for this difficulty tier.',
          };
        }
        if (response.status === 401 || response.status === 403) {
          throw new AiEngineError('AI engine authentication failed', 503);
        }
        if (response.status >= 400 && response.status < 500) {
          const detail = typeof payload?.detail === 'string'
            ? payload.detail
            : 'Invalid adaptive learning request';
          throw new AiEngineError(detail, response.status);
        }
        throw new AiEngineError('AI engine returned an unexpected error', 503);
      }

      return payload;
    } catch (err) {
      if (err instanceof AiEngineError) {
        throw err;
      }
      if (err.name === 'AbortError') {
        throw new AiEngineError('AI engine request timed out', 503);
      }
      throw new AiEngineError('AI engine is currently unavailable', 503);
    } finally {
      clearTimeout(timer);
    }
  }

  async checkHealth() {
    const data = await this._request('/health', { requireAuth: false });
    return {
      healthy: data?.status === 'healthy',
      status: data?.status || 'unknown',
    };
  }

  async getSubjects() {
    return this._request('/api/v1/questions/subjects');
  }

  async getTopics(subjectCode) {
    const query = new URLSearchParams({ subject_code: subjectCode }).toString();
    return this._request(`/api/v1/questions/topics?${query}`);
  }

  async startSession({ studentId, subjectCode, topicCode }) {
    return this._request('/api/v1/sessions/', {
      method: 'POST',
      body: {
        student_id: studentId,
        subject_code: subjectCode,
        topic_code: topicCode,
      },
    });
  }

  async getNextQuestion(sessionId) {
    return this._request(`/api/v1/sessions/${encodeURIComponent(sessionId)}/next-question`);
  }

  async getQuestionHint(questionDbId, hintIndex = 0) {
    const query = new URLSearchParams({ hint_index: String(hintIndex) }).toString();
    return this._request(`/api/v1/questions/${encodeURIComponent(String(questionDbId))}/hint?${query}`);
  }

  async submitAttempt({
    sessionId,
    questionDbId,
    submissionId,
    selectedOptionId,
    hintsUsed = 0,
    timeTakenSeconds = null,
  }) {
    return this._request('/api/v1/attempts/', {
      method: 'POST',
      body: {
        session_id: sessionId,
        question_db_id: questionDbId,
        submission_id: submissionId,
        selected_answer: { option_id: selectedOptionId },
        hints_used: hintsUsed,
        time_taken_seconds: timeTakenSeconds,
      },
    });
  }

  async getStudentProgress(studentId) {
    return this._request(`/api/v1/students/${encodeURIComponent(studentId)}/progress`);
  }
}

module.exports = new AiEngineGateway();
module.exports.AiEngineError = AiEngineError;
