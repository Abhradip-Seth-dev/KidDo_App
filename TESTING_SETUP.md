# KidDo_App — External Tester Setup & Verification Guide

This guide explains how to clone, configure, start, and test **KidDo_App** (Flutter + Node.js/Express + PostgreSQL + Python FastAPI AI Engine) from the `feature/ai-engine-integration` branch.

---

## 1. Prerequisites

Ensure the following tools are installed on your machine:

- **Git**
- **Docker Desktop** (running, with Docker Compose)
- **Node.js & npm** (Node.js 18+ recommended)
- **Python 3.13** (`python3.13` — required for prebuilt `pydantic-core` wheels in `ai_engine/requirements.txt`)
- **Flutter SDK** (3.x, with Chrome for Web or Android SDK/device for Android)

---

## 2. Clone the Feature Branch

```bash
git clone -b feature/ai-engine-integration https://github.com/Abhradip-Seth-dev/KidDo_App.git
cd KidDo_App
```

---

## 3. Environment & Service Setup

### A. Start PostgreSQL (Docker)

From `backend/`:

```bash
cd backend
docker compose up -d postgres
docker compose ps postgres
```

Wait until `kiddo-postgres` reports `healthy` on port `5432`.

---

### B. Configure & Start the Python AI Engine (`ai_engine/`)

1. Create a Python 3.13 virtual environment and install dependencies:
   ```bash
   cd ../ai_engine
   python3.13 -m venv .venv
   source .venv/bin/activate      # On Windows: .venv\Scripts\activate
   pip install --upgrade pip
   pip install -r requirements.txt
   ```

2. Create your local `ai_engine/.env` from the template:
   ```bash
   cp .env.example .env
   ```
   Edit `ai_engine/.env` for your local machine:
   - `DATABASE_URL`: PostgreSQL connection string (matches `backend/.env` for local Docker: `postgresql://kiddo_user:kiddo_password@localhost:5432/kiddodb`).
   - `DB_SCHEMA`: `ai_engine` (keeps AI tables isolated from Prisma's `public` schema).
   - `SECRET_KEY`: Set a random local development secret.
   - `INTERNAL_API_KEY`: Set a shared local secret (must **exactly match** `AI_INTERNAL_API_KEY` in `backend/.env`).

3. Start the FastAPI AI engine (port `8000`):
   ```bash
   uvicorn main:app --host 0.0.0.0 --port 8000
   ```
   On first startup, FastAPI creates the `ai_engine` schema/tables and seeds the adaptive question bank.

---

### C. Configure, Migrate, Seed & Start the Node.js Backend (`backend/`)

1. Install dependencies and generate the Prisma Client:
   ```bash
   cd ../backend
   npm install
   npm run db:generate
   ```

2. Create your local `backend/.env` from the template:
   ```bash
   cp .env.example .env
   ```
   Edit `backend/.env`:
   - `DATABASE_URL`: Local PostgreSQL connection string (`postgresql://kiddo_user:kiddo_password@localhost:5432/kiddodb?schema=public`).
   - `JWT_SECRET`: Set a strong random local development secret.
   - `AI_ENGINE_URL`: `http://localhost:8000`
   - `AI_INTERNAL_API_KEY`: Must **exactly match** `INTERNAL_API_KEY` in `ai_engine/.env`.
   - `CORS_ORIGINS`: Leave empty for local `localhost` / `127.0.0.1` Flutter Web, or add comma-separated web origins.

3. Apply existing Prisma migrations (never reset or drop an existing database):
   ```bash
   npm run db:status
   npm run db:deploy
   ```

4. Seed baseline data (run once on a fresh database; do **not** re-run casually on populated databases):
   ```bash
   npm run seed
   npm run seed:features
   ```
   *(Note: `npm run seed` already runs `seed_games.js` internally.)*

5. Start the Express backend (port `3000`):
   ```bash
   npm run dev
   ```

---

### D. Configure & Run Flutter (`kiddo_app/`)

1. Install Dart/Flutter dependencies:
   ```bash
   cd ../kiddo_app
   flutter pub get
   ```

2. Run with the appropriate `--dart-define=API_BASE_URL=...` for your target:
   - **Flutter Web (same machine — default):**
     ```bash
     flutter run -d chrome
     ```
     *(Uses `http://localhost:3000/api` by default.)*

   - **Android Emulator:**
     ```bash
     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
     ```

   - **Physical Android Phone (same Wi-Fi network):**
     Find your development machine's LAN IP (e.g., `ipconfig getifaddr en0` on macOS) and run:
     ```bash
     flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:3000/api
     ```

---

## 4. Recommended Startup Order

1. **PostgreSQL** (`docker compose up -d postgres` in `backend/`)
2. **FastAPI AI Engine** (`uvicorn main:app --host 0.0.0.0 --port 8000` in `ai_engine/`)
3. **Express Backend** (`npm run dev` in `backend/`)
4. **Flutter Frontend** (`flutter run ...` in `kiddo_app/`)

---

## 5. Health-Check URLs & Troubleshooting

- **Express Health:** `GET http://localhost:3000/api/health` → `200 OK`
- **FastAPI Health:** `GET http://localhost:8000/health` → `200 OK` (`{"status":"healthy","database":"connected"}`)
- **Express → FastAPI Gateway Health (requires JWT):** `GET http://localhost:3000/api/adaptive/health` → `200 OK`

**Common Issues:**
- **`503 AI engine is currently unavailable`:** Ensure FastAPI is running on port `8000` and `AI_ENGINE_URL` in `backend/.env` matches.
- **`503 AI engine authentication failed`:** Ensure `AI_INTERNAL_API_KEY` in `backend/.env` matches `INTERNAL_API_KEY` in `ai_engine/.env` (empty keys fail closed).
- **`pydantic-core` wheel build fails during `pip install`:** Use **Python 3.13** (`python3.13 -m venv .venv`), not Python 3.14.
- **Android device cannot reach `localhost:3000`:** Pass `--dart-define=API_BASE_URL=http://10.0.2.2:3000/api` (emulator) or your machine's LAN IP (physical device).

---

## 6. Test Scenarios Checklist

1. **Register / Login:** Create a new student account on the Login/Sign-Up screen and verify session persistence on reload.
2. **Open Adaptive Learning:** Tap the AI Adaptive banner on Home (or navigate to `/adaptive`).
3. **Select Subject & Topic:** Pick a subject (e.g., `MATH`) and a topic (e.g., `MATH-U1`).
4. **Start Session & Retrieve Question:** Confirm a difficulty-matched question loads (`beginner`).
5. **Request Hint:** Tap **Hint** and verify hint text loads without revealing the answer key.
6. **Submit Correct & Incorrect Answers:** Submit answers and verify feedback, explanation, and point changes (`+5` / `-2` for beginner).
7. **Verify Progress Persistence:** Tap **Finish** (or reload the app) and confirm overall score and tracked topic mastery persist.
8. **Duplicate Submission Idempotency:** Verify that repeated/retried submissions for the same attempt do not award duplicate points or IQ/coins.
9. **Empty Question Pool:** When all questions in a difficulty tier are exhausted, verify the UI displays the **Question Pool Exhausted** state distinctly from **Topic Mastered**.
