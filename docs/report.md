# ClubHub final report - working draft

**Course:** Advanced Mobile Development, T19<br>
**Team:** [TO BE COMPLETED BY THE TEAM - names and student IDs]<br>
**Version:** Draft; pending team, deployment and real-device evidence

This report is prepared from the implementation and local verification available in
the project folder. Replace the marked fields and attach authentic deployment,
device and contribution evidence before submitting it as a final report.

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

**Release status:** core code and local checks are complete. A production HTTPS API,
Android release installation on a real phone, seeded demonstration accounts, a
hosted repository and final defense evidence are still required. This draft does not
claim those external release gates are complete.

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
| Club directory | Search, category filter, sort and pagination | API and Flutter implementation; deploy before external demo |
| Account lifecycle | Register, login, refresh rotation and logout | API integration tests; demo credentials still to be seeded |
| Membership lifecycle | Request, approve/reject, assign club role | API validates membership and club scope |
| Club announcements | Read and publish with private-club membership checks | API role and membership guards |
| Polls | Create, list, close by time and vote once | Unique database index and API tests |
| Dues | Create dues and track member payments | Member-scoped reads and officer ledger |
| Mobile architecture | Feature-oriented Flutter app using BLoC/Cubit | Static analysis and Flutter tests |
| Production release | HTTPS API, APK/AAB, device rehearsal and version tag | Not complete; see Section 10 |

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

**Add before submission:** [A real architecture screenshot/diagram from the final
deployment and a screenshot of the running mobile app.]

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

**Add before submission:** [Production API URL and final endpoint table, once
deployed.]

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

**Production controls still required:** HTTPS termination, secret-manager values,
restrictive CORS origins, database network access controls, backups and monitoring.
No production endpoint or secrets are included in this draft.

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
| Android | Release compilation using a test-only invalid API URL | Passed; the nonfunctional APK was removed after validating the packaged manifest |

Live local smoke checks returned HTTP 200 for the landing page, Flutter web bundle,
API health and club directory. Invalid registration returned the expected
validation error, and browser-to-API CORS behavior was checked. These are local
verification results, not proof of production deployment or real-device operation.

**Attach before submission:** [CI run link, test output, screenshots and a real
device test checklist completed by the team.]

## 10. Release, demonstration and known limitations

The project book requires an HTTPS API deployment, an Android release artifact
installed and tested on a real phone, demonstration data/accounts, a versioned
release, a hosted collaborative repository and final defense materials.

At the time this draft was prepared:

- The API and database have not been deployed to a public HTTPS host.
- No production Android APK/AAB is available; final packaging requires the
  deployed HTTPS API URL.
- Android SDK licenses are now accepted and `flutter doctor -v` reports no
  toolchain issues. Release compilation passed, but the test-only APK was
  discarded because it used a deliberately invalid API URL; a production build
  still requires the deployed HTTPS API URL.
- A real Android phone is reported available by the user, but is not connected
  to this workstation and installation has not yet been performed.
- Demo users and seeded clubs have not been prepared.
- A personal GitHub repository has been created and configured as the local
  `origin`, but it currently has no branches and contains no project code; there is
  no PR history or issue board yet.
- The landing page and Flutter web app are local builds; web deployment is an
  optional bonus and does not replace the mobile deliverable.
- The local API used temporary signing secrets; restarting it invalidates issued
  sessions. Production must use persistent unique secrets stored outside source.

**Final release fields:** API URL `[PENDING]`; APK/AAB URL `[PENDING]`; release tag
`v1.0.0` `[PENDING]`; demo accounts `[PENDING]`; demo video `[PENDING]`.

## 11. Team contributions and conclusion

The team roster and individual contributions were not present in the project
folder. Do not submit invented attributions. Complete this table with the actual
members and link each contribution to reviewed commits or pull requests.

| Member and student ID | API contribution | Flutter contribution | Tests/reviews/evidence |
|---|---|---|---|
| [Member 1 - complete] | [Complete] | [Complete] | [PR/commit links] |
| [Member 2 - complete] | [Complete] | [Complete] | [PR/commit links] |
| [Member 3 - complete] | [Complete] | [Complete] | [PR/commit links] |
| [Additional members, if any] | [Complete] | [Complete] | [PR/commit links] |

ClubHub has a working local full-stack implementation with club-scoped permissions,
documented architecture, automated checks and an advanced search feature. The
remaining work is chiefly release and defense evidence: deploy securely, build
and test the Android release on the available physical phone, prepare demo data,
record real contributions, and complete the report and presentation with authentic
screenshots and links.
