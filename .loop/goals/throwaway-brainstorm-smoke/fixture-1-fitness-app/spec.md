# Fitness Tracking App

**Date:** Wednesday-June-25-2026
**Status:** proposed
**Approach:** C — Cross-platform React Native app with offline-first sync, focused on casual gym-goers
**Author:** /brainstorm smoke fixture

---

## 1. Problem

People who go to the gym inconsistently lose motivation because they have no lightweight way to log workouts, see progress, and build a streak. Existing fitness apps are over-built for serious athletes (training cycles, macro tracking, social feeds) and under-built for the casual user who just wants to know "did I show up this week?". The result: people download a fitness app, abandon it within two weeks, and revert to memory.

### 1.1 The core problem

Casual gym-goers need a frictionless way to log completed workouts in under ten seconds and see a weekly streak that rewards consistency over volume. Anything more elaborate (nutrition, sleep, social) is a distraction from the core loop of "log → streak → return".

### 1.2 The agenda boundary

This is a **product surface** spec. The output is a consumer-facing mobile app plus the small backend needed to sync a user's log across devices. The product surface is what users install. User data is the workout log itself (owned by the user, exportable). There is no engine-internal layer here — this fixture is not a Nav framework feature, it is a sample topic chosen to exercise the `/brainstorm` smoke.

### 1.3 Adjacent risks

- **Privacy and health-data compliance.** Even though we don't collect medical-grade data, storing workout history plus location (gym check-ins) may trigger GDPR/CCPA obligations and Apple Health / Google Fit integration rules in some regions.
- **Battery and sensor accuracy.** Continuous GPS, heart-rate polling, and background sync can drain phone battery quickly. Casual users will delete the app if it kills their phone by 3pm.
- **Scope creep into nutrition and sleep.** It is tempting to add a food log because "everyone else has one". This must be explicitly non-goal for v1; see §3.
- **Platform fragmentation.** Cross-platform React Native cuts both ways — it ships to both stores quickly, but health-platform integrations (HealthKit, Google Fit) require native bridges that defeat the time savings.

## 2. Goal

After this spec ships, a casual gym-goer can download the app, create a workout log entry in under ten seconds, and see a weekly streak grow. The user can read their last 30 days of workouts offline. The user does NOT need an account to try the app — sign-up is required only to enable cross-device sync. Before this spec: a person trying to track workouts consistently has nothing better than a notes app. After this spec: they have a single-purpose tool that rewards showing up.

## 3. Non-goals

- **Nutrition tracking, calorie counting, macro tracking.** Out of scope for v1. Deferred to a separate spec; needs its own data model and review pipeline.
- **Social feed, friend graphs, sharing to social media.** Out of scope. The streak is private to the user; virality is not the growth strategy.
- **Wearable device integration beyond phone sensors.** Apple Watch / Garmin / Whoop integration is a separate spec. Phone-only for v1.
- **Trainer dashboards and B2B multi-client management.** Even though option (D) in the question surfaced this, it is a fundamentally different product (B2B SaaS, multi-tenancy) and would belong in its own spec.
- **Workout plan generation / AI coach.** Out of scope. We are a log, not a coach.

## 4. Design

The boundary is: the phone app owns the workout log and the streak; a thin cloud sync service owns cross-device consistency; neither owns analytics or social. The phone is the source of truth offline; the cloud is best-effort eventual consistency.

### 4.1 Architecture overview

A React Native app wraps a single local SQLite store (workout entries, timestamps, notes). A background sync job pushes unsynced entries to a thin Node.js / Postgres backend when the network is available. The backend stores one row per workout per user, no aggregation, no analytics. A weekly streak is computed client-side from the local store — no server roundtrip needed for the core loop. The app's home screen shows the current week as a row of seven cells; filling a cell is the entire core action.

### 4.2 Components / Zones

- **Mobile app (product surface).** Owns the workout log model, the streak computation, the home screen, and the entry form. Depends on the sync client to push deltas. Depends on the local SQLite store for offline reads.
- **Sync client (product surface).** Owns the offline-queue and the push protocol. Depends on the mobile app for trigger events (entry added, app foregrounded). Depends on the backend API.
- **Backend API (product surface).** Owns the per-user workout row store and authentication. Depends on a managed Postgres and a managed auth provider. Does not depend on the mobile app's UI state.
- **Local SQLite store (product surface).** Owns the offline-first read path. Used by the mobile app directly.
- There is no shared zone and no harness zone in this fixture. This is a standalone product, not a Nav framework feature.

### 4.3 Data flow

1. User opens the app for the first time → mobile app reads from local SQLite, shows an empty week.
2. User taps today's cell → mobile app opens the entry form → user picks an exercise template and sets/reps → mobile app writes the entry to SQLite, marks it `synced=false`.
3. Mobile app schedules a background sync → sync client pushes the unsynced entry to the backend API → backend stores it, returns the canonical entry with a server-assigned ID.
4. Mobile app updates the local row to `synced=true` and stores the server ID.
5. On subsequent app open, the home screen reads from SQLite (always), and a fresh-sync check pulls any new entries from the server (e.g., a workout logged on another device).

### 4.4 Error handling

- **Network failure during sync.** Detection: sync client receives a non-2xx or a timeout. Recovery: leave the entry marked `synced=false`, retry on next foreground or on a 15-minute background interval. No user-facing error — sync is invisible to the user in the common case.
- **Backend rejection of a duplicate entry.** Detection: server returns 409 on the unique `(user_id, local_id)` constraint. Recovery: client treats the server row as canonical, drops the local copy. No data loss.
- **Local SQLite corruption.** Detection: read query throws. Recovery: app shows a recovery screen that offers to wipe and resync from the server. Last-write-wins per entry; the server is the tiebreaker.
- **User deletes account.** Detection: account-delete request. Recovery: backend hard-deletes all workout rows; on next open, the mobile app sees the token is invalid and returns the user to the sign-up screen with a confirmation.

### 4.5 Testing strategy

- **Smoke: `tools/test_app_smoke.sh`** — launches the app against a fixture SQLite store with three pre-seeded entries, asserts the home screen renders, the streak shows 3, and a new entry can be added offline.
- **Sync smoke: `tools/test_sync_smoke.sh`** — runs the backend against a fixture Postgres, posts a workout, kills the network mid-sync, asserts the entry is queued and retried.
- **Acceptance tests (UI):** Drive the entry form with Detox or Maestro, assert time-to-first-entry under ten seconds on a fresh install.
- The acceptance criteria in §5 are checked by these smoke scripts at `/verify` time.

## 5. Acceptance criteria

- AC-1: A fresh install on iOS shows the empty home screen and lets the user log a workout in under ten seconds.
- AC-2: An entry logged offline is persisted in local SQLite and shows up on the home screen before any network call.
- AC-3: When the device comes online, the offline entry is pushed to the backend within 15 minutes (background sync) or immediately on next foreground.
- AC-4: The weekly streak counter increments by one for each day with at least one logged entry and decrements correctly when an entry is deleted.
- AC-5: The app continues to render the last-known home screen and full entry history when the device is offline.
- AC-6: The app is rejected from the App Store / Play Store for health-data privacy violations zero times (manual review at submission time).

## 6. Open questions

- **Monetization model.** Is the app free, freemium, or paid? Deferred — this spec is scope-agnostic. Trigger: once we have 1k weekly active users, revisit.
- **Apple Health / Google Fit read integration.** Reading existing workouts from the system health app would be a UX win. Deferred to a follow-on spec because it requires native bridge code and review process.
- **Push notifications for streak protection.** "You usually work out on Wednesdays" reminder. Deferred — needs a notification service and a privacy review.
- **Account deletion UX.** Soft-delete vs hard-delete, retention period, and what to show the user mid-deletion. Escalated to a separate spec when the first user actually requests deletion.

## 7. References

- `kb/principles.md` — YAGNI ladder; informs the non-goals list and the "log only, no coach" stance.
- `kb/rules.md` — concrete-vs-acceptance rule; informs the AC-1 through AC-6 mechanical verifiability.
- Fixture sibling: `fixture-2-internal-tool/spec.md` — exercises the same scaffold against an internal-tool topic to show the scaffold is topic-agnostic.
- This is a smoke fixture, not a production spec. It is a worked example of the spec-scaffold template, not a real product plan.
