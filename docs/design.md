# ClubHub design document - T19

## 1. Product

ClubHub helps university student associations replace scattered spreadsheets and chat
messages with one place to discover clubs, request membership, read announcements,
vote in polls and track dues. Club officers manage only the clubs in which they hold
an approved role.

### Actors

- **Student visitor:** browses the public directory and creates an account.
- **Club member:** requests membership, reads allowed club content, votes and sees
  their own dues.
- **Treasurer:** manages announcements, polls and dues for their club and sees its
  dues ledger.
- **President:** manages club details, membership requests, officer assignments and
  all club operations.
- **Platform administrator:** operational role reserved for trusted administration;
  it is not assignable during public registration.

### Prioritized user stories

| ID | Priority | User story | Acceptance criteria |
|---|---|---|---|
| US-01 | Must | As a visitor, I can browse and search clubs so that I can find an association. | Paginated directory supports text search, category filtering and sorting. |
| US-02 | Must | As a student, I can register, log in, refresh my session and log out. | Passwords are hashed; access tokens expire; refresh tokens rotate and are stored hashed. |
| US-03 | Must | As a student, I can create a club so that I can lead an association. | The creator receives an approved president membership; client-supplied ownership is ignored. |
| US-04 | Must | As a student, I can request membership in a club. | Duplicate requests are rejected and a request starts in pending state. |
| US-05 | Must | As a president, I can approve or reject requests and appoint a treasurer. | Only that club's president can change membership status or assign treasurer. |
| US-06 | Must | As an officer, I can publish announcements. | Only a president or treasurer can publish; announcements are visible only to approved members, even in public clubs. |
| US-07 | Must | As an officer, I can create a poll and an approved member can vote once. | Only approved members can view polls; polls have a closing time and reject invalid options, closed polls and duplicate votes. |
| US-08 | Must | As an officer, I can create dues and record payments. | Only approved members can view dues; amounts use integer minor units, members see their own payment and officers see their club ledger. |
| US-09 | Must | As a president, I can update my club details. | A president can update only the club with their approved president membership. |
| US-10 | Must | As a member, I cannot access another club's protected resources. | Authorization is checked against an approved membership in the requested club for announcements, polls, dues and other protected operations. |
| US-11 | Should | As a returning student, I can see the cached directory while offline. | Cached data is shown before a network refresh; a network failure is surfaced without hiding cached results. |
| US-12 | Should | As a student, I can search with a short delay while typing. | Search is debounced and only the latest query is sent. |
| US-13 | Should | As a student, I receive clear loading, empty, validation and retry states. | Forms show server validation details; failed optimistic join or vote actions roll back. |

### Scope and advanced feature

The T19 core scope is the club directory, membership requests and approval, roles,
announcements, polls with one vote per approved member, and dues tracking. The
selected advanced feature is **advanced search**: MongoDB text search, category
filtering, sorting and debounced search in Flutter. This is listed as an advanced
feature in the project book. Push notifications are not implemented.

## 2. Data model

All identifiers are MongoDB ObjectIds. Timestamps are maintained on the documents.

| Collection | Main fields | Relationships and rationale |
|---|---|---|
| `users` | `name`, normalized unique `email`, `passwordHash`, `globalRole`, `refreshTokens` | Password hashes and refresh-token hashes are excluded from normal reads. Refresh sessions are embedded because they are small authentication state owned by one user. |
| `clubs` | `name`, `description`, `category`, `isPrivate`, `ownerId` | `ownerId` references the creator. Club content references the club so that it can be paginated independently. |
| `memberships` | `clubId`, `userId`, `role`, `status` | References both users and clubs. A unique `(clubId,userId)` index prevents duplicate membership records. |
| `announcements` | `clubId`, `authorId`, `title`, `body` | References club and author; announcements are independently paginated by club and date. |
| `polls` | `clubId`, `authorId`, `question`, `options[]`, `closesAt` | Options are embedded because they are small, fixed poll values and are read with their poll. |
| `pollVotes` | `pollId`, `userId`, `optionIndex` | Separate documents allow a unique `(pollId,userId)` index to enforce one vote under concurrent requests. |
| `dues` | `clubId`, `title`, `amountCents`, `dueDate`, `payments[]` | Payments are embedded because each payment belongs to one due item and is normally read or updated with it. Each entry has `userId`, `status` and `paidAt`. |

### Indexes

- `users.email` unique; `users.refreshTokens` for token lookup.
- `clubs.name` unique; text index on name and description; category, owner and
  creation-date indexes for filters and sorting.
- `memberships.(clubId,userId)` unique; `(clubId,status,createdAt)` for officer
  membership lists.
- `announcements.(clubId,createdAt)` and `polls.(clubId,createdAt)` for feeds.
- `pollVotes.(pollId,userId)` unique and `(pollId,optionIndex)` for vote counts.
- `dues.(clubId,dueDate)` and `(clubId,payments.userId)` for ledger queries.

## 3. API and authorization

All routes are under `/api/v1`. Success payloads use `data`; list payloads also
include bounded pagination. Errors use `{ "error": { "status", "message", "fields?" } }`.
Bodies, query parameters and identifiers are validated; unknown object fields are
dropped.

| Method and path | Access | Success | Main errors |
|---|---|---:|---|
| `GET /health` | Public | 200 | — |
| `POST /auth/register` | Public student registration | 201 | 409 duplicate email, 422 invalid fields |
| `POST /auth/login` | Public | 200 | 401 invalid credentials, 422 invalid fields, 429 rate limit |
| `POST /auth/refresh` | Public rotating refresh token | 200 | 401 invalid/reused token, 429 rate limit |
| `POST /auth/logout` | Authenticated | 204 | 401 unauthenticated |
| `GET /clubs` | Public directory | 200 | 400 invalid query |
| `POST /clubs` | Authenticated student | 201 | 401 unauthenticated, 422 invalid fields |
| `GET /clubs/:clubId` | Authenticated | 200 | 400 invalid id, 404 missing club |
| `PATCH /clubs/:clubId` | President of that club | 200 | 403 wrong role/club, 404 missing club, 422 invalid fields |
| `POST /clubs/:clubId/memberships` | Authenticated student | 201 | 404 missing club, 409 duplicate request |
| `GET /clubs/:clubId/memberships/me` | Authenticated own membership | 200 | 400 invalid id |
| `GET /clubs/:clubId/memberships` | President or treasurer of that club | 200 | 403 wrong role/club |
| `PATCH /clubs/:clubId/memberships/:membershipId` | President of that club | 200 | 403 wrong role/club, 404 missing membership, 422 invalid fields |
| `GET /clubs/:clubId/announcements` | Approved member of that club | 200 | 403 not an approved member, 404 missing club |
| `POST /clubs/:clubId/announcements` | President or treasurer of that club | 201 | 403 wrong role/club, 422 invalid fields |
| `GET /clubs/:clubId/polls` | Approved member of that club | 200 | 403 not an approved member, 404 missing club |
| `POST /clubs/:clubId/polls` | President or treasurer of that club | 201 | 403 wrong role/club, 422 invalid fields |
| `POST /clubs/:clubId/polls/:pollId/votes` | Approved member of that club | 201 | 403 not a member, 409 closed/duplicate vote, 422 invalid option |
| `GET /clubs/:clubId/dues` | Approved member (own payments) or club officer (ledger) | 200 | 403 not an approved member, 404 missing club |
| `POST /clubs/:clubId/dues` | President or treasurer of that club | 201 | 403 wrong role/club, 422 invalid fields |
| `PATCH /clubs/:clubId/dues/:dueId/payments/:userId` | President or treasurer of that club | 200 | 403 wrong role/club, 404 missing payment, 422 invalid fields |

### Permission rules

| Operation | Visitor | Approved member | Treasurer | President |
|---|---:|---:|---:|---:|
| Browse directory | Yes | Yes | Yes | Yes |
| Create club / request membership | Signed-in student | No duplicate request | No duplicate request | No duplicate request |
| Read announcements and polls | No | Yes | Yes | Yes |
| Vote | No | Once per poll | Once per poll | Once per poll |
| Read personal dues | No | Own payment | Own payment | Own payment |
| Read or update the club dues ledger | No | No | Own club | Own club |
| Publish announcements, polls and dues | No | No | Own club | Own club |
| Review membership requests / edit club | No | No | No | Own club |

Platform administrators are a trusted operational role and are not granted by
public registration. They do not bypass the approved-membership requirement for
reading announcements, polls or dues. A role in club A never grants access to club B.

## 4. Flutter application

### Screen wireframes

```text
Register / Login
+--------------------------------------+
| ClubHub                              |
| Name (register only)                 |
| Email                                |
| Password                             |
| [Create account] / [Sign in]         |
| Validation and server errors         |
+--------------------------------------+

Club directory
+--------------------------------------+
| ClubHub                         Logout|
| [Search clubs...] [Category] [Sort]   |
| Loading / Empty / Error with retry    |
| Club card: name, description, category|
|                                [+ Club]|
+--------------------------------------+

Club details
+--------------------------------------+
| Name, category, description          |
| [Request to join] / membership status |
| Announcements | Polls | Dues          |
| Officer actions: create and manage    |
| Member list and approval (president)  |
+--------------------------------------+
```

### Navigation map

```text
App start -> AuthGate
  signed out -> Login <-> Register
  signed in  -> Club directory
                 -> Create club
                 -> Club details
                      -> Membership status / officer member management
                      -> Announcements
                      -> Polls / vote
                      -> Dues / payment status
```

`go_router` guards authenticated routes. The directory supports cache-then-network
loading. Forms and lists expose loading, empty, content and error states.

### State and layer ownership

| BLoC/Cubit | Responsibilities |
|---|---|
| `AuthCubit` | Register, login, persisted session and logout state. |
| `ClubListBloc` | Directory loading, cache/network state and debounced search/filter. |
| `ClubCreateCubit` | Club creation and field-level API validation failures. |
| `ClubDetailsCubit` | Membership, member management, announcements, polls, votes and dues; optimistic join/vote updates roll back on failure. |

The UI depends on domain repository contracts. Data implementations use Dio and
map server failures at the data boundary. GetIt is the composition root. Access
and refresh tokens use platform secure storage; concurrent 401 responses share one
refresh operation.

## 5. Architecture

### System

```text
Flutter app (BLoC/Cubit, repositories, Dio)
               | HTTPS / JSON / Bearer token
               v
Express API -> routes -> Zod controllers -> services -> Mongoose -> MongoDB
```

### One feature: club directory

```text
ClubListScreen
    -> ClubListBloc (debounce, loading/error/cache state)
        -> ClubRepository (domain contract)
            -> ClubRepositoryImpl (data layer)
                -> ClubRemoteDataSource -> Dio -> GET /api/v1/clubs
                    -> clubs route -> controller/Zod -> service -> Club model
```

The domain layer imports neither Flutter nor Dio. API authorization and business
rules are enforced on the server, not trusted to the client.

## 6. Team plan, risks and status

### Team responsibilities

The project book expects each member to contribute to both the API and app and to
explain the full system at defence. The following is a proposed, balanced
full-stack allocation for review, testing and presentation preparation. It is not
evidence of work already completed; the team must update it to match actual
contributions and link reviewed PRs/commits.

| Member | Student ID | Proposed API responsibility | Proposed Flutter responsibility | Evidence to add |
|---|---|---|---|---|
| KINI Jacob | BS00702 | Auth, session lifecycle and API integration | Registration, login, secure session and release coordination | Auth/API and app PRs; device test evidence |
| KANTAGBA Efraim | To be confirmed | Clubs, directory/search and membership authorization | Club directory, search and join workflow | Club/membership tests and paired app/API PRs |
| BATIONO Betranel | To be confirmed | Announcements, polls and vote integrity | Announcements, polls and voting UI/state | Poll/announcement tests and paired app/API PRs |
| COULIBALY Faez | To be confirmed | Dues, payments and data integrity | Member/officer dues workflows | Dues tests, paired app/API PRs and rehearsal evidence |

This division gives every member an API and Flutter area; it remains a proposal
until each person confirms their actual work and evidence.

### Risks and release gates

| Risk / gate | Current status | Action |
|---|---|---|
| API reachable over HTTPS with managed MongoDB | Health and public directory returned HTTP 200 on 2026-11-29; earlier requests briefly returned 503 | Rehearse database-backed multi-role workflows and check availability before defense. |
| Android release APK / app bundle | Release APK built with deployed API URL | Publish Git tag/release `v1.0.0` and attach the APK. |
| Real-phone installation and demo | APK installed and launched on Xiaomi Android 16 | Rehearse and capture the required multi-role workflow on the real device. |
| Seeded demo data and role accounts | Synthetic president, treasurer and member plus club/records seeded on 2026-11-29 | Keep passwords private; rehearse the multi-role phone demo. |
| Hosted repository, reviews and issue board | Code pushed to GitHub | Confirm instructor access and provide reviewed PR/issue-board evidence. |
| Vercel web deployment | `https://clubhub-mocha-chi.vercel.app`; Flutter app and API URL verified | Rehearse the deployed app against production data. |
| Final report, slides and demo video | Draft sources exist; final evidence pending | Complete team/contribution details and produce the report/slides PDFs and <=3-minute demo video. |

### Verification completed locally

API type-check, integration tests and build pass. Flutter formatting, analysis and
tests pass. The local Windows and web builds were generated. These checks do not
replace hosted repository history, release tag, real-phone feature rehearsal or
defence deliverables.
