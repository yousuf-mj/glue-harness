# sample-web

A tiny shop used to test `make-verify`. No dependencies, no company content.

- Start: `npm start` (env `PORT`, default 4317; `DATA_DIR`, default `./data`, holds `basket.json`).
- Seed user: `demo@example.test` / `demo-pass`.
- Routes: `GET /health`, `GET /`, `GET /login`, `POST /login`, `POST /basket/add`.
- API (JSON): `POST /api/login` (returns a token), `GET /api/items`, `GET /api/old-items` (redirects to `/api/items`), `GET` and `POST /api/basket` (send `Authorization: Bearer <token>`). The API and the web page share one basket.
- Sessions live in memory and end when the server restarts.
