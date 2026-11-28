# ClubHub — T19 Student Associations

ClubHub helps university clubs manage their directory, membership requests, private announcements, one-vote-per-member polls, and membership dues. This implementation follows the T19 requirements in the supplied Advanced Mobile Development project book.

## Repository

- `api/` — Node.js 24+, Express 5, MongoDB, Mongoose and TypeScript
- `web/` — standalone ClubHub landing page and generated Flutter web app
- `app/` — Flutter mobile application, feature-first Clean Architecture and BLoC
- `docs/design.md` — editable user stories, data model, permissions, wireframes and architecture
- `docs/design.pdf` — six-page T19 design document for submission
- `docs/report.md` / `docs/report.pdf` — report working draft; team and release evidence are pending
- `docs/slides.md` / `docs/slides.pdf` — defense slides working draft; replace placeholders before presenting
- `render.yaml` — Render Blueprint for the API; Atlas URI and frontend origin must be configured privately
- `api/requests.http` — ready-to-run REST examples
- `.github/workflows/ci.yml` — type-checks, tests, formatting and analysis

## Start locally

### API and MongoDB with Docker

Copy `.env.compose.example` to `.env`, replace both JWT secrets with different random values of at least 32 characters, then run:

```powershell
docker compose up --build
```

The API is available at `http://localhost:4000`; MongoDB is bound to the local machine. The API validates its configuration at startup and refuses to start with missing or weak secrets.

To run the API without Docker, install MongoDB 7+, copy `api/.env.example` to `api/.env`, edit the secrets, and run:

```powershell
cd api
npm ci
npm run dev
```

### Flutter app

Install the current stable Flutter SDK, then:

```powershell
cd app
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:4000
```

`10.0.2.2` is the Android emulator's host alias. For Windows or web, use `http://127.0.0.1:4000`; for a release build, pass the deployed HTTPS API URL using `--dart-define=API_URL=...`.

Create a student account in the app, then create a club. Its creator becomes that club's president. A second account can request membership; the president approves requests and can assign the treasurer role.

### Website and web app

The public landing page is separate from the Flutter app. Build the Flutter web app into `web/app`, then serve `web/` as the static site root:

```powershell
cd app
$webOutput = Join-Path (Split-Path -Parent $PWD.Path) 'web\app'
flutter build web --release --no-wasm-dry-run --base-href=/app/ --output=$webOutput --dart-define=API_URL=http://127.0.0.1:4000
cd ..\web
python -m http.server 5173
```

Open `http://localhost:5173` for the landing page or `http://localhost:5173/app/` for the application. Set `API_URL` to the deployed HTTPS API when building for production.

## REST API

All endpoints are prefixed with `/api/v1`. Except for health, registration, login, refresh, and the club directory, endpoints require `Authorization: Bearer <accessToken>`. List responses use `{ data, pagination: { page, limit, total, pages } }`; maximum page size is 50. Request fields are validated and unknown fields are removed.

| Method | Endpoint | Access |
|---|---|---|
| GET | `/health` | Public health check |
| POST | `/auth/register` | Public; creates a student account |
| POST | `/auth/login` | Public; issues short-lived access and rotating refresh tokens |
| POST | `/auth/refresh` | Public; rotates the hashed refresh token |
| POST | `/auth/logout` | Authenticated; revokes the presented refresh token |
| GET | `/clubs?page=&limit=&search=&category=&sort=` | Public searchable directory; `sort=name\|newest` |
| POST | `/clubs` | Authenticated; creator becomes president |
| GET / PATCH | `/clubs/:clubId` | Authenticated read / president update |
| POST | `/clubs/:clubId/memberships` | Authenticated join request |
| GET | `/clubs/:clubId/memberships/me` | Authenticated current user's membership |
| GET | `/clubs/:clubId/memberships?page=&limit=&status=` | President or treasurer |
| PATCH | `/clubs/:clubId/memberships/:membershipId` | President approves/rejects and assigns member/treasurer |
| GET | `/clubs/:clubId/announcements?page=&limit=` | Authenticated; private-club announcements restricted to approved members |
| POST | `/clubs/:clubId/announcements` | President or treasurer |
| GET | `/clubs/:clubId/polls?page=&limit=` | Authenticated |
| POST | `/clubs/:clubId/polls` | President or treasurer |
| POST | `/clubs/:clubId/polls/:pollId/votes` | Approved member; one vote per poll |
| GET | `/clubs/:clubId/dues?page=&limit=&status=` | Approved member; members see only their own payments, officers see the club ledger |
| POST | `/clubs/:clubId/dues` | President or treasurer |
| PATCH | `/clubs/:clubId/dues/:dueId/payments/:userId` | President or treasurer records a payment |

Error responses have one shape: `{ "error": { "status": 403, "message": "...", "fields": {} } }`. See the runnable [HTTP examples](api/requests.http).

## Security and T19 rules

- Club roles are resolved from the authenticated user's approved membership in the specific club on every protected request. A president of club A has no authority in club B.
- Refresh tokens are high-entropy random values; only HMAC-SHA-256 hashes are stored. Rotation uses an atomic MongoDB update, and logout revokes the active token.
- Passwords use bcrypt; access tokens expire after 15 minutes.
- Forwarded client IP headers are ignored by default. Set `TRUSTED_PROXIES` to explicit proxy IPs/CIDR ranges only when deploying behind a trusted reverse proxy; this protects auth rate limits from spoofed `X-Forwarded-For` headers.
- Poll votes have a unique MongoDB index on `(pollId, userId)`, so simultaneous duplicate votes cannot both succeed.
- Private-club announcements require an approved membership. Dues responses are scoped to the current member or to an officer in that club.
- `helmet`, auth rate limits, a 64 KB JSON body limit, Zod validation and indexes are enabled.

## Advanced feature

ClubHub implements **advanced search**: MongoDB text search over club names/descriptions, category filtering, name/newest sorting, and a 350 ms debounced Flutter search. This is one of the project book's approved advanced features; push notifications are suggested by T19 but are not mandatory when another advanced feature is implemented.

The mobile app also implements cache-then-network directory loading, secure token storage with shared concurrent refresh, guarded declarative navigation, server validation messages, and optimistic join/vote updates with rollback.

## Tests and checks

```powershell
cd api
npm ci
npm run typecheck
npm test
npm run build

cd ..\app
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

API integration tests start an isolated MongoDB using `mongodb-memory-server` and exercise authentication, resource workflows, vote uniqueness and cross-club authorization.

## Release and deployment checklist

- Deploy the API and MongoDB Atlas with TLS; configure `MONGODB_URI`, distinct JWT secrets, `CORS_ORIGIN`, and `NODE_ENV=production` in the hosting provider's secret manager.
- Build the production app with the deployed HTTPS URL: `flutter build apk --release --dart-define=API_URL=https://<your-api-host>`.
- Install and demonstrate the release build on a real phone, as required by the course.
- Push the repository to the group's Git host, add the instructor, use reviewed pull requests, and maintain the group's issue board and contribution history.

These hosting, group and real-device steps require accounts, credentials or hardware outside this source package; no secrets are included.

### Render and MongoDB Atlas setup

`render.yaml` defines the API Docker service and health check. After this project is
available in a hosted Git repository, create a Render Blueprint from that repository.
Create the Atlas database first, then configure `MONGODB_URI` and `CORS_ORIGIN` as
private Render environment variables; the Blueprint generates distinct JWT secrets.
Set `CORS_ORIGIN` to the exact deployed browser-app origin(s), comma-separated and
without trailing slashes.

Restrict Atlas network access to the outbound addresses documented for the Render
service/plan; do not use `0.0.0.0/0` for a production database. Proxy trust is
intentionally unset until Render's ingress source ranges have been verified.
Configure `TRUSTED_PROXIES` only with those explicit addresses, never a wildcard.
Until then, verify the authentication rate-limit behavior through the deployed
reverse proxy before inviting public users.
