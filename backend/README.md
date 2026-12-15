# Mendylime AI Backend

Backend ini menyediakan AI teks OpenAI dan token sesi OpenAI Realtime WebRTC. API key permanen hanya disimpan di environment/secret manager backend.

- Node.js 22
- `npm install`
- Copy `.env.example` to `.env` and set `OPENAI_API_KEY`
- Firebase Admin credentials must be available to the backend runtime
- Keep `REQUIRE_FIREBASE_AUTH=true` in production
- `npm start`

Endpoints:
- `GET /health`
- `POST /chat` with JSON `{ "message": "...", "history": [] }`
- `POST /realtime-token` returns a short-lived OpenAI Realtime client secret

Both AI endpoints require a Firebase ID token from an email-verified user by default. Do not disable this in production.

## Trusted Admin setup

Run `node scripts/set-admin-claim.js admin@domainmu.id` only from a trusted operator environment with Firebase Admin Application Default Credentials. Never expose a service-account JSON or set custom claims from the Flutter client.
