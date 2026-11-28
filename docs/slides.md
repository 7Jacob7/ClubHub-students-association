# ClubHub defense slides - working draft

**T19 Advanced Mobile Development**<br>
**Team:** [Complete names and student IDs]<br>
**Status:** Draft - replace placeholders and rehearse using the deployed release.

## Slide 1 - ClubHub

**Student association management, in one mobile app**

- Discover clubs
- Manage membership and club roles
- Announcements, polls and dues
- Team: [names]

## Slide 2 - The problem

- Club information is scattered across chat and spreadsheets.
- Membership status and officer responsibilities are hard to track.
- Polls and dues need clear, club-scoped records.
- Goal: one mobile workflow with server-enforced permissions.

## Slide 3 - What we built

- Flutter mobile app and Express/TypeScript API
- MongoDB persistence
- Student registration and session refresh
- Searchable club directory and membership workflow
- Announcements, polls and dues

## Slide 4 - User journey

1. Register and browse clubs.
2. Search by name or category.
3. Request membership.
4. President approves and assigns roles.
5. Members read updates, vote and view their dues.

**Show:** [real Android device screen recording or screenshots]

## Slide 5 - Architecture

```text
Flutter UI -> BLoC/Cubit -> repositories -> Dio
                                      | HTTPS JSON
Express routes -> controllers -> services -> Mongoose -> MongoDB
```

- Feature modules on the API and app
- Domain repository contracts separate UI from transport
- Server, not client visibility, is the authorization authority

## Slide 6 - Data and integrity

- Users, clubs, memberships, announcements, polls, votes and dues
- Unique `(clubId,userId)` prevents duplicate memberships.
- Unique `(pollId,userId)` enforces one vote per poll under concurrency.
- Due payments are scoped to member or club officer.
- Search and feed indexes support directory and club views.

## Slide 7 - Security

- bcrypt password hashes; short-lived access tokens
- Hashed, rotating refresh tokens
- Per-club role checks on every protected operation
- Validation, auth rate limits, Helmet and bounded JSON bodies
- Forwarded client IPs ignored unless proxy addresses are explicitly trusted

## Slide 8 - Advanced feature

**Advanced club search**

- MongoDB text search over names and descriptions
- Category filter, sorting and pagination
- Flutter search debounce and explicit loading/error states
- Selected as the advanced feature in place of push notifications

**Show:** [search demo with deployed/seeded data]

## Slide 9 - Verification

- API type check, tests and production build: passed locally
- Flutter formatting, analysis and tests: passed locally
- Windows and web builds: passed locally
- Android release compilation: passed; the test APK used an invalid placeholder URL and was discarded
- `npm audit`: no known vulnerabilities in the recorded run
- Local health, directory, landing page, bundle and CORS smoke checks: passed

**Show:** [CI run and real-phone test evidence]

## Slide 10 - Demo

1. Sign in as a student and search for a club.
2. Request membership and show the pending state.
3. Sign in as president and approve the request.
4. Publish an announcement or poll.
5. Vote as the approved member and show the result.
6. Show the member's own dues view.

**Demo accounts:** [seed and record safe credentials outside this source file]

## Slide 11 - Release status

- HTTPS API: [deployment URL]
- Android APK/AAB: [release link]
- Device test: phone reported available but not connected; [phone model, Android version, date and result]
- Release tag: `v1.0.0` [link]
- Web version: [optional deployed URL]

Do not present local builds as a production deployment.

## Slide 12 - Team and lessons

- Member 1: [name, API + app contribution]
- Member 2: [name, API + app contribution]
- Member 3: [name, API + app contribution]
- Lessons: enforce club scope on the server; model concurrency with indexes;
  separate app state from transport; test authorization across clubs.
- Questions
