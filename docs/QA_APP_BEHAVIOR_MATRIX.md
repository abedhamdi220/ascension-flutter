# Life Game — Full Application Behaviour Test Matrix

This matrix defines expected behaviour at the user/app boundary. It deliberately separates automated Flutter coverage from checks that require Android OS/device execution. A scenario is **not passed** merely because it is listed here; record an observed result and device/API level before changing its status. The current automation contains 12 app-level integration journeys plus the existing unit/widget suite; none of the new integration journeys has been executed in this authoring environment.

## Status legend

- **Unit/widget** — expected to be exercised by the existing `test/` suite.
- **Integration added** — exercised through the running application by `integration_test/app_user_journeys_test.dart`; still must be executed on an emulator/device.
- **Device required** — depends on Android permission UI, alarms, process lifecycle, reboot, or native receiver behaviour.
- **Gap** — a specific automated journey still needs to be added or existing coverage needs a verified run.

## 1. Startup, first launch, and onboarding

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| START-01 | Fresh install, no profile, onboarding incomplete | Splash completes, onboarding is shown, Home is not reachable prematurely | Integration added |
| START-02 | Skip on first optional onboarding page | Moves to profile page only; required profile fields cannot be skipped | Integration added + unit policy |
| START-03 | Empty/whitespace name | Progress is blocked and inline validation appears | Integration added + widget |
| START-04 | Missing date of birth | Progress is blocked with a clear message | Integration added + widget |
| START-05 | Select valid birth date and complete onboarding | Profile and completion flag are persisted before Main opens | Integration added |
| START-06 | Future or impossible birth date in persisted data | Profile is considered unusable; user is sent back to onboarding safely | Integration added for malformed key; future-date edge remains unit-only |
| START-07 | Returning user with valid profile and completion flag | Splash completes and Main opens without onboarding | Integration added |
| START-08 | Completion flag true but profile absent/corrupt | Main is not opened; onboarding is shown without crashing | Integration added for malformed profile; absent profile covered by policy test |
| START-09 | Profile exists but completion flag false | Replay/onboarding path is selected and existing profile data is preserved | Unit policy; add journey |
| START-10 | Bootstrap/storage initialization throws | Startup failure screen offers retry; no partial dependency graph is used | Widget + device smoke |
| START-11 | Retry after transient startup failure | Initialization runs once at a time and reaches a valid destination | Gap |

## 2. Navigation and application shell

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| NAV-01 | Select each of the five primary tabs | Correct destination becomes active | Integration added |
| NAV-02 | Switch tabs repeatedly | No duplicate routes/controllers; visited tab state remains stable | Widget + integration added |
| NAV-03 | Swipe between tabs | Selected tab indicator follows the visible page | Widget; verify on device |
| NAV-04 | Open a detail/subroute | Bottom navigation hides or becomes unselected according to route policy | Route observer widget tests |
| NAV-05 | Select a tab while a nested route is open | Nested route is popped before switching tabs | Widget + device back test |
| NAV-06 | Android system Back on a nested page | Only the nested route closes; app shell remains | Widget + Device required |
| NAV-07 | Android Back on a root tab | App follows platform exit policy; no accidental data loss | Device required |
| NAV-08 | Notification opens a session/deep route | Correct route is opened only for a current, matching session ID | Routing unit tests; Device required |
| NAV-09 | Unknown/stale notification payload | Ignored safely; unrelated session is never opened | Routing unit tests |

## 3. Home and cross-feature summaries

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| HOME-01 | Empty/new profile | Stable default level, attention, title, piece, streak and summaries | Controller/widget; integration bootstrap |
| HOME-02 | Populated profile/progress | Name, age, level, XP and progress reflect persisted sources | Controller/widget |
| HOME-03 | Business/Plan/Foundation/Profession data changes | Home aggregate refreshes without stale or double-counted values | Repository/controller tests; add cross-feature integration |
| HOME-04 | Return from background | Home refreshes and reconciles time/date-sensitive summaries | Unit/widget + Device required |
| HOME-05 | Day boundary/timezone/DST change | Daily totals and streaks use the correct day key once | Domain tests; add controlled-clock journey |

## 4. Focus, Spend, Recover, and cognitive games

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| FOCUS-01 | Open Spend from Home | Correct Spend flow opens; no session is created merely by opening it | Integration added |
| FOCUS-02 | Start valid Spend session | Session and start timestamp persist; elapsed time begins once | Integration added + controller/service tests |
| FOCUS-03 | Rapid/double Start | Only one active session and one notification schedule exist | Concurrency unit tests |
| FOCUS-04 | Pause, resume, and app background/foreground | Elapsed time excludes paused periods and remains monotonic | Controller/service tests + Device required |
| FOCUS-05 | Reach target threshold | One decision/prompt is emitted; acknowledgement is durable and not repeated | Unit/service tests |
| FOCUS-06 | Reach maximum session cap | Session stops/caps accounting exactly once | Unit/service tests + Device required |
| FOCUS-07 | Cancel/finish Spend | Active state, timers and alarms are cleared; earned/charged values are correct | Integration added + unit tests |
| FOCUS-08 | Recover at zero/low/upper resource boundaries | Inputs are validated and resulting attention/resource is clamped correctly | Domain/controller tests |
| FOCUS-09 | Chess start, pause, finish, abnormal interruption | One session receipt/ledger event; completion recovery is idempotent | Controller/service tests + Device required |
| FOCUS-10 | Chess completion receipt replay | Duplicate event cannot award or persist twice | Unit/concurrency tests |
| FOCUS-11 | Stroop correct/incorrect answers, timeout, restart | Score, time and accumulated play time remain consistent | Widget/controller tests |
| FOCUS-12 | Schulte valid/invalid taps, completion and best record | Only valid sequence advances; best time is persisted once | Widget/controller tests; integration covers app background/resume input gating |
| FOCUS-13 | Recover/Spend/Chess route opened while a modal or nested route exists | Navigation and overlay state remain consistent | Integration covers Recover → Schulte → Home; Spend nested route covered |
| FOCUS-14 | Malformed active-session preference | App recovers safely and clears/quarantines invalid state | Preferences/service tests |

## 5. Foundation, Profession, and skill lifecycle

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| SKILL-01 | First app seed | Default roots/presets are complete and are not duplicated on repeated startup | Repository/seed/controller tests |
| SKILL-02 | Add, edit, and delete a Foundation subskill | Parent/child indexes and displayed summaries update correctly | Integration covers create/parent link; edit/delete remain controller/widget coverage |
| SKILL-03 | Add points at exact level boundary | XP/level/progress update once; level-up overlay appears only when appropriate | Domain/controller/widget |
| SKILL-04 | Delete skill with active or pending session | Deletion is blocked or session is safely reconciled; no orphan session remains | Service/controller tests |
| SKILL-05 | Choose profession preset | Preset and generated skill tree are restored idempotently | Integration covers Tour Guide preset and persisted profession; tree node state remains widget/controller |
| SKILL-06 | Custom profession/characteristics/skills CRUD | Names are validated; all dependent views/indexes stay consistent | Controller tests; custom UI journeys remain |
| SKILL-07 | Skill practice start/pause/resume/complete/cancel | Exactly one persisted session; points/rewards are granted only on valid completion | Integration covers start/manual pause-resume/background-resume/weighted completion/acknowledgement; cancel and failure remain service/UI gaps |
| SKILL-08 | Resume after process death | Recovery coordinator offers/executes the correct recovery path and rejects stale IDs | Service tests + Device required |
| SKILL-09 | Complete with missing/deleted skill | No unrelated skill receives the result; error is safe and recoverable | Unit/controller tests |

## 6. Plan: goals and tasks

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| PLAN-01 | Empty Plan screen | Empty state and Add Goal action are available | Widget + integration added |
| PLAN-02 | Empty/whitespace goal name | Save is blocked with field validation | Integration added + widget |
| PLAN-03 | Valid goal creation | Goal persists and appears in the list | Integration added |
| PLAN-04 | End date before start date | Invalid date range is rejected or normalized according to rules | Domain/controller; add UI test |
| PLAN-05 | Create task inside goal date range | Task appears on the correct day | Integration added |
| PLAN-06 | Task outside goal date range | Save is rejected with actionable validation | Domain/controller/widget |
| PLAN-07 | Daily recurring task | Correct daily instances are created; no duplicates after refresh/restart | Controller tests; add persistence integration |
| PLAN-08 | Complete/uncomplete task repeatedly | Counts and goal progress stay consistent; no duplicate reward | Integration covers completion and one-time goal completion; repeat/uncomplete remains controller coverage |
| PLAN-09 | Delete one occurrence vs entire series | Only the requested occurrence/series is removed | Controller tests; add UI journey |
| PLAN-10 | Complete/delete goal with linked tasks | Dependent tasks and achievement state remain consistent | Controller tests; add UI journey |

## 7. Business and financial transactions

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| BIZ-01 | Empty Business state | Empty state exposes Add Project | Widget + integration added |
| BIZ-02 | Create valid commercial/personal-skill project | Trimmed project is persisted and listed once | Widget + integration added |
| BIZ-03 | Empty name, invalid/negative/over-limit budget | Form blocks invalid input and shows validation | Widget/controller tests |
| BIZ-04 | Edit project with no transactions | Updated fields are visible and persisted | Controller/widget; add integration |
| BIZ-05 | Lower initial budget below historical expenses | Update is rejected without mutating old project/ledger | Controller tests |
| BIZ-06 | Promote/Purchase | Budget decreases by exact integer cents; no overdraft | Unit/controller + integration (Purchase and Promote) |
| BIZ-07 | Sell | Revenue and budget increase by exact integer cents | Unit/controller + integration |
| BIZ-08 | New Customer | Customer count increases by one; money balance is unchanged | Unit/controller + integration |
| BIZ-09 | Zero, malformed, too precise and excessive transaction amounts | Save blocked; no ledger mutation | Unit/widget/controller |
| BIZ-10 | Concurrent financial actions | Mutations serialize; balance never becomes negative | Concurrency tests |
| BIZ-11 | Delete project with transactions | Project and all linked transactions are removed together | Controller tests; add UI journey |
| BIZ-12 | Failure halfway through deletion | Original project and ledger are restored; failure is surfaced | Controller rollback tests |
| BIZ-13 | Reopen Business/tab/app | Ledger-derived totals remain equal to stored transaction history | Repository tests; integration added for tab revisit |
| BIZ-14 | Multiple projects and different levels | Dashboard totals and leading-level progress remain correct | Domain/controller tests |

## 8. Eye Break, notifications, and Android lifecycle

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| OS-01 | Eye Break enabled/disabled | No break is dispatched while disabled; enabling restores intended behavior | Service tests |
| OS-02 | 15/20/30 minute interval | Due time is calculated from the selected supported interval | Domain/service tests |
| OS-03 | Screen tracking starts/stops across route scope | Only eligible foreground work time is accumulated | Service/widget tests |
| OS-04 | App enters background/foreground during countdown | Background is not incorrectly counted as eligible foreground time | Service tests + Device required |
| OS-05 | Break due while transaction/dialog/overlay is open | Break is deferred and dispatched once when safe | Deferred-dispatch tests |
| OS-06 | Complete/dismiss/defer an eye break | Reset/pending state follows the selected action without duplicate dispatch | Service/widget tests |
| OS-07 | Notification permission granted/denied/revoked | Features degrade safely and settings reflect effective availability | Device required |
| OS-08 | Exact alarm permission available/unavailable | Scheduling uses supported fallback or reports failure without false success | Device required |
| OS-09 | Schedule, replace, cancel, restore notifications | Same logical alarm is idempotent; stale alarms are removed | Unit tests + Device required |
| OS-10 | Tap notification when app cold/warm/backgrounded | Payload queues until navigation/recovery is ready, then routes once | Queue/routing unit tests + Device required |
| OS-11 | Tap notification for stale/foreign session ID | No unrelated route/session action occurs | Routing unit tests |
| OS-12 | Reboot device | Persisted eligible alarms are restored by native receiver | Device required |
| OS-13 | Force-stop/process death | On next app start, state is reconciled and duplicate alarms/results are avoided | Device required |

## 9. Profile, inventory, achievements, reports, and settings

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| USER-01 | Profile opens from Home | Correct saved profile and progress summary appear | Widget + integration navigation |
| USER-02 | Replay onboarding | Existing saved profile remains unchanged unless explicit edit is performed | Policy/controller tests |
| USER-03 | Inventory locked/unlocked item | Locked items cannot be equipped; unlocked valid items can | Controller/widget tests; unlock/equip integration remains |
| USER-04 | Select skin/title and leave/reopen | Selection persists and Home/Profile reflect it | Controller tests; selection integration remains |
| USER-05 | Achievements before/after milestone | Unlock happens once and references valid catalogue entries | Domain/controller/widget |
| USER-06 | Statistics with empty and populated data | Empty state is safe; totals match source records | Integration visits empty/initial statistics periods; populated totals remain controller/widget |
| USER-07 | Daily reports with no report / one / many dates | Correct day ordering, detail route and back navigation | Integration covers empty reports; one/many dates and detail route remain controller/widget |
| USER-08 | Toggle dark/light theme | Theme changes live and persists through restart | Integration added |
| USER-09 | Change Eye Break/session notification settings | Preference and native scheduling remain synchronized | Controller/service + Device required |
| USER-10 | Invalid thresholds/unsupported interval | Values are rejected or fall back to documented defaults | Preferences/controller tests |
| USER-11 | Storage write failure in settings/profile | User receives failure feedback; previous saved state is retained | Fake repository/controller tests |

## 10. Data integrity, resilience, accessibility, and responsive behaviour

| ID | Scenario | Expected result | Coverage |
|---|---|---|---|
| DATA-01 | Fresh database and all boxes missing | Bootstrap opens all boxes and seeds required defaults once | Hive/seed tests |
| DATA-02 | Every supported schema migration path | Existing user data is preserved and schema version advances only after success | Migration tests |
| DATA-03 | Unknown/malformed legacy enum or JSON values | Data is quarantined/defaulted safely; app remains navigable | Repository/preferences tests |
| DATA-04 | Interrupted/failed persistence operation | No partial ledger/parent-child state is silently accepted | Repository/controller tests |
| DATA-05 | Repeated refresh/restart | Seed, completion receipts and one-shot operations remain idempotent | Unit/concurrency tests |
| UI-01 | Small viewport and landscape | No overflow, clipped primary actions or inaccessible bottom controls | Widget tests + Device required |
| UI-02 | Large text scaling | Labels wrap/scale, content remains scrollable, no hidden submit action | Widget tests + Device required |
| UI-03 | Keyboard open on forms/sheets | Inputs and submit buttons remain reachable above IME | Widget tests + Device required |
| UI-04 | Screen reader semantics | Actions expose labels, selected states and validation feedback | Semantics/widget + Device required |
| UI-05 | Repeated fast taps/back gestures | No duplicate submissions, overlapping sheets or navigation corruption | Widget/integration; add stress journeys |

## Execution record

Use one record per emulator/device run:

| Date | Device / API | OS version | Build commit | Test command | Passed | Failed | Skipped | Notes / artifact |
|---|---|---|---|---|---:|---:|---:|---|
| Not run | — | — | — | — | — | — | — | Flutter SDK is not available in the current authoring environment. |

## Release gate

Do not declare the app production-ready until:

1. `flutter analyze` has no errors and all agreed warnings are triaged.
2. `flutter test --coverage` passes, with measured coverage reviewed by critical feature/layer rather than relying on a single overall percentage.
3. All twelve integration journeys in `integration_test/` pass on the supported emulator; native notification behaviour is also verified on a physical Android device.
4. Device-required cases OS-01 through OS-13 are recorded, including permission-denied, reboot and process-death outcomes.
5. UI-01 through UI-05 are checked on the smallest supported viewport and an accessibility text-scale configuration.
6. A release-mode Android build installs, starts, navigates, persists data and restores eligible state without debug-only assumptions.
