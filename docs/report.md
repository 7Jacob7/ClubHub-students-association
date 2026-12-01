# ClubHub final report - working draft

**Course:** Advanced Mobile Development, T19<br>
**Team:** KINI Jacob (BS00702), KANTAGBA Efraim, BATIONO Betranel, COULIBALY Faez<br>
**Version:** Draft; deployment and device checks completed, remaining student IDs and defense evidence pending

This report is prepared from the implementation and verification recorded for the
project. Complete the marked team fields and attach authentic screenshots,
demonstration and contribution evidence before final submission.

## 1. Executive summary

ClubHub is a full-stack student-association management application. Students can
discover clubs, create an account, request membership, read announcements, vote in
polls and track dues. Club officers manage only their own club's operations. The
mobile client is built with Flutter and BLoC/Cubit; the API uses Express, TypeScript,
Mongoose and MongoDB.

The completed local implementation includes account registration and authentication,
a searchable directory, club-specific membership and roles, announcements, polls
with one vote per approved member, and dues tracking. Advanced search combines
MongoDB text search, category filtering, sorting and a debounced Flutter search.

**Release status:** the Android release APK was installed and launched on a Xiaomi
Android 16 phone, the repository is hosted on GitHub, and the web app is deployed
on Vercel. The Vercel build was verified to use the deployed Render API; CORS,
health and the public club-directory request returned successful responses on
2026-11-29. Synthetic demo accounts and role workflows are now seeded; a tagged
release, full feature-rehearsal evidence and final defense materials remain pending.

## 2. Problem, goals and scope

Student associations often coordinate through disconnected chat channels,
spreadsheets and informal payment lists. This makes club information difficult to
find and makes membership status, voting and financial records hard to manage
consistently.

ClubHub provides a shared mobile workflow:

1. Browse clubs using a paginated, searchable directory.
2. Register and authenticate as a student.
3. Request to join a club and view the request status.
4. Let the club president review requests and appoint a treasurer.
5. Publish announcements, run polls and manage dues for approved members.
6. Enforce all permissions in the API, scoped to the requested club.

The T19 core scope is implemented. Push notifications are not included; advanced
search is the selected advanced feature. The standalone landing page and Flutter
web build are supplementary and do not replace the required Android application.

## 3. Requirements and acceptance

| Requirement | Implemented behavior | Evidence / remaining gate |
|---|---|---|
| Club directory | Search, category filter, sort and pagination | API and Flutter implementation; production web deployment verified |
| Account lifecycle | Register, login, refresh rotation and logout | API integration tests; synthetic demo accounts seeded |
| Membership lifecycle | Request, approve/reject, assign club role | API validates membership and club scope |
| Club announcements | Read and publish with private-club membership checks | API role and membership guards |
| Polls | Create, list, close by time and vote once | Unique database index and API tests |
| Dues | Create dues and track member payments | Member-scoped reads and officer ledger |
| Mobile architecture | Feature-oriented Flutter app using BLoC/Cubit | Static analysis and Flutter tests |
| Production release | HTTPS API, APK/AAB, device rehearsal and version tag | API, APK installation, Vercel CORS and seeded roles verified; tag, video and full device rehearsal remain |

The full prioritized stories and detailed API permission matrix are maintained in
the accompanying design document.

## 4. System architecture

```text
Flutter mobile client
  screens -> BLoC/Cubit -> repository contracts -> Dio data sources
                         | HTTPS, JSON, access token
                         v
Express API -> validated routes/controllers -> services -> Mongoose -> MongoDB
```

The app separates presentation, domain contracts and data implementations. The
domain layer does not depend on Flutter widgets or Dio. GetIt wires dependencies.
Dio attaches access tokens and coordinates refresh so concurrent unauthorized
requests do not independently rotate the same session.

The API is organized by feature modules. Routes apply authentication, input
validation and club-role guards; controllers translate HTTP payloads; services
enforce business rules; Mongoose models define persistence and database indexes.
The server is the authority for access checks. Hiding an action in the client is
not considered authorization.

**Add before submission:** [A screenshot of the deployed app and final architecture
diagram, if the team has updated one.]

## 5. Data design and API

The main collections are users, clubs, memberships, announcements, polls, poll
votes and dues. User and club identities are referenced by ObjectId. Memberships
are separate records so that status and role can be indexed and checked
independently. Poll options are embedded in their poll; votes are separate and have
a unique `(pollId, userId)` index. Due payment entries are embedded with their due
record because they are normally read and updated in that context.

Important indexes include unique normalized user email, unique club name, unique
club/user membership, unique poll/user vote, directory text search and feed/ledger
indexes by club and date. The unique vote index is an important concurrency
constraint: two simultaneous requests from one member cannot both create a vote.

The versioned API uses `/api/v1`. It validates request data, removes unknown object
fields, bounds pagination and returns a consistent error envelope. Club-scoped
authorization verifies that the actor's approved membership and role belong to
the club in the route. Members see their own dues payment; officers see their
club's ledger.

The deployed API base URL is `https://clubhub-api-5mi4.onrender.com`; its
`/api/v1/health` endpoint returned `{"status":"ok"}` and its public club directory
returned HTTP 200 on 2026-11-29. Attach the endpoint table from the README.

## 6. Mobile experience and state management

The app starts at an authentication gate. Signed-out users can register or sign in;
authenticated users reach the club directory, create a club or open club details.
Club details expose membership state, announcements, polls and dues. Officer
actions are offered according to the current club role, while the API independently
enforces the same policy.

`AuthCubit` owns registration, login, persisted session state and logout.
`ClubListBloc` owns cached/network directory loading, search, filters and list
errors. `ClubCreateCubit` owns club creation and field-level validation. The club
details state owner coordinates membership, member management, announcements,
polls/votes and dues. Network errors are surfaced; optimistic join/vote changes
roll back when the API rejects them.

The directory loads cached data before refreshing from the network. Search is
debounced. Tokens are stored using secure platform storage. Navigation guards
prevent unauthenticated access to protected app routes but do not replace server
authorization.

**Add before submission:** [Real screenshots: sign in, directory, club details,
membership request, poll and dues on the Android device.]

## 7. Advanced feature: search

Advanced search is the selected feature beyond the required T19 core. The API
supports MongoDB text search across club names and descriptions, category
filtering, sorting and pagination. The Flutter directory debounces keystrokes to
avoid sending a request for every character and keeps directory state explicit
while requests are pending or fail.

Search behavior is validated at the API boundary, and the directory's response
shape includes pagination metadata. This feature improves discovery without
requiring every club record to be downloaded to the device.

**Add before submission:** [Demonstrate the deployed search with a seeded dataset;
attach a screenshot and a short measured response-time observation.]

## 8. Security and privacy

Security controls are applied at multiple layers:

- Passwords are stored as bcrypt hashes; raw passwords are never persisted.
- Access tokens are short-lived. Refresh tokens are high-entropy values, stored
  only as HMAC-SHA-256 hashes, rotated on refresh and revoked on logout.
- Authentication endpoints have rate limits. Forwarded IP headers are ignored
  unless explicit trusted proxy addresses are configured.
- Helmet security headers, a bounded JSON body size, Zod validation and database
  uniqueness constraints reduce common API risks.
- Club role checks are performed for every protected operation and scoped to the
  club identifier in the request.
- Private-club announcements require approved membership. Dues reads are limited
  to the member's own record or that club's officers.
- Unique indexes protect membership identity and one-vote-per-poll invariants,
  including concurrent requests.

An earlier proxy trust configuration could have allowed a client to spoof
`X-Forwarded-For` and evade IP-based rate limiting. The API now trusts no forwarded
headers by default and supports an explicit trusted-proxy allowlist. A regression
test covers the default behavior.

**Production controls to confirm before public use:** verify that `CORS_ORIGIN`
contains only the deployed Vercel origin and any required development origins;
confirm the Atlas IP access list is restricted to Render's documented outbound
addresses; review backup and monitoring settings. Production secrets must remain
in the hosting provider's secret manager and must never be copied into this report.

## 9. Verification and test results

The local validation run recorded for this project completed:

| Component | Check | Result |
|---|---|---|
| API | TypeScript type check | Passed |
| API | Automated tests (3 tests in the recorded run) | Passed |
| API | TypeScript production build | Passed |
| Flutter | Formatting check | Passed |
| Flutter | Static analysis | Passed |
| Flutter | Automated tests (10 tests in the recorded run) | Passed |
| Dependencies | `npm audit` | 0 known vulnerabilities reported at that run |
| Desktop | Windows release build | Passed |
| Web | Flutter web build and local HTTP smoke checks | Passed |
| Android | Release APK built with the deployed HTTPS API URL | Passed; installed and launched on the connected Xiaomi Android 16 phone |
| Production API | `GET /api/v1/health`, `GET /api/v1/clubs` | HTTP 200 on 2026-11-29; seeded demo club is discoverable in the production directory |
| Vercel web | Landing page and Flutter `/app/#/register` | Loaded; production JavaScript bundle contains the Render API URL |
| Production CORS | OPTIONS preflight and public directory request from Vercel origin | OPTIONS 204 and directory 200; `Access-Control-Allow-Origin` matched the Vercel origin |
| Production demo flow | Registration/login, club creation, memberships, announcements, poll/vote, dues | Passed with synthetic president, treasurer and member accounts; seed refresh tokens revoked |

Earlier local smoke checks returned HTTP 200 for the landing page, Flutter web
bundle, API health and club directory. Invalid registration returned the expected
validation error, and local browser-to-API CORS behavior was checked. The deployed
Vercel site is `https://clubhub-mocha-chi.vercel.app`; its production app shell
loaded and its API bundle/CORS configuration were verified. Initial API requests
on 2026-11-29 returned HTTP 503, then subsequent requests returned HTTP 200; check
the free service's availability again during the final rehearsal.

**Attach before submission:** [CI run link, test output, screenshots and a real
device test checklist completed by the team.]

## 10. Release, demonstration and known limitations

The project book requires a deployed API, an Android release installed and
demonstrated on a real phone, seeded demo data/accounts, a tagged release,
a hosted repository and final defense materials.

Verified or reported release state:

- API: `https://clubhub-api-5mi4.onrender.com`; health and public directory
  returned HTTP 200 on 2026-11-29, and the directory returned one persisted club.
  Earlier checks that day returned HTTP 503 before later retries succeeded;
  rehearse availability again before the defense.
- Android: Release APK built with that API URL, installed and launched on a
  Xiaomi 24115RA8EI running Android 16 on 2026-11-28. A complete multi-role
  feature rehearsal and screenshots have not yet been recorded.
- APK artifact: `app/build/app/outputs/flutter-apk/app-release.apk`,
  SHA-256 `667DE82D1067EE69A3D29761296DB598A165533813B3D36A49C5C6E7EC82F0AB`.
- Repository: project code is pushed to the hosted GitHub repository. The
  instructor invitation, reviewed pull requests and issue-board evidence must
  still be confirmed by the team.
- Web: `https://clubhub-mocha-chi.vercel.app`; landing page and Flutter
  registration page loaded, the bundle contains the Render API URL, and an API
  preflight from this origin returned 204 with the matching allowed-origin header.
- Synthetic demo accounts and a separate demo club were seeded on 2026-11-29.
  President, treasurer and member permissions were exercised; passwords are
  demo-only and are not stored in this repository.
- Demo club: `ClubHub Demo 2026112922124bfedf`. Login email roles: president
  `clubhub-demo-president-2026112922124bfedf@example.test`, treasurer
  `clubhub-demo-treasurer-2026112922124bfedf@example.test`, member
  `clubhub-demo-member-2026112922124bfedf@example.test`. Passwords were shared
  privately and are intentionally excluded from repository documents.
- Git tag `v1.0.0`, attached release asset, and a demo video of no more than
  three minutes are still pending.
- The final report, slides, screenshots, team roster and individual contribution
  evidence need completion. Do not include production secrets or real personal
  credentials.

**Final release fields:** API URL `https://clubhub-api-5mi4.onrender.com`; Vercel
URL `https://clubhub-mocha-chi.vercel.app`; APK release asset `[PENDING]`; GitHub
tag/release `v1.0.0` `[PENDING]`; demo credentials `[shared privately; not in
repository]`; demo video `[PENDING]`.

## 11. Team contributions and conclusion

The team supplied four member names, with only Jacob KINI's student ID available.
The work split below is a proposed plan for review and rehearsal, not a claim that
these people already completed those tasks. Confirm actual contributions, add the
remaining student IDs, and link each person's reviewed PRs/commits before
submission.

| Member and student ID | API contribution (proposed; confirm actual) | Flutter contribution (proposed; confirm actual) | Tests/reviews/evidence |
|---|---|---|---|
| KINI Jacob (BS00702) | Auth, sessions and integration | Auth screens, secure session and release coordination | [Actual tests/PRs; device evidence] |
| KANTAGBA Efraim ([ID to add]) | Clubs, directory/search and membership authorization | Directory, search and join workflow | [Actual tests/PRs] |
| BATIONO Betranel ([ID to add]) | Announcements, polls and vote integrity | Announcements, polls and voting UI/state | [Actual tests/PRs] |
| COULIBALY Faez ([ID to add]) | Dues, payments and data integrity | Member/officer dues workflows | [Actual tests/PRs] |

ClubHub has a working local full-stack implementation with club-scoped permissions,
documented architecture, automated checks and an advanced search feature. The
remaining work is chiefly release and defense evidence: rehearse database-backed
multi-role flows, publish the tagged APK release, record real contributions, and
complete the report and presentation with authentic screenshots and links.

## 12. Use of AI tools

AI assistants were used during implementation support, troubleshooting, test and
deployment guidance, and drafting/editing project documentation. The team must
review the final code and text, understand the implementation, and accurately
describe any additional AI use before submission.
