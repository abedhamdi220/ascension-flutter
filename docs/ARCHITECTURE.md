# Architecture & How Ascension Works

Ascension follows a **feature-first, local-first architecture** with strict separation between presentation (`lib/features/`), application wiring (`lib/app/`), pure domain rules (`lib/core/domain/`), and persistence/services (`lib/core/data/`, `lib/core/services/`).

---

## 1. Startup Flow

```text
main()
  └── _BootstrapRoot
        └── AppBootstrap.initialize()
              ├── Initialize Hive CE, register adapters & run schema migrations
              ├── Instantiate repositories (Progress, Points, Skills, Profession, ...)
              ├── Initialize PointsService
              ├── Run SeedService (initial state & idempotent foundation presets)
              ├── Initialize AttentionService & apply daily decay if due
              ├── Initialize SessionService
              └── Build AppDependencies -> LifeGameApp
```

All startup failures are caught by `_BootstrapRoot` and routed to `StartupFailureScreen` with a retry trigger.

---

## 2. Core Services (`lib/core/services/`)

| Service | Responsibility |
| --- | --- |
| `points_service.dart` | Validates and records immutable XP ledger entries; rebuilds character XP totals |
| `session_service.dart` | Manages timed skill sessions, recovery, and completion awards |
| `attention_service.dart` | Tracks attention (`0–100%`), recovery gains, and `06:00` daily decay |
| `seed_service.dart` | Seeds initial progress and default Foundation skills idempotently |
| `schema_migration_service.dart` | Handles safe local schema migrations across app versions |
| `screen_time_tracker.dart` | Accumulates active screen time for eye-rest reminders |
| `overlay_queue.dart` | Serializes overlays and lets time-sensitive eye breaks pre-empt celebrations |
| `skill_session_deletion_guard.dart` | Prevents deleting skills tied to active/protected sessions |

---

## 3. Progression & Economy Formulas

All constants live in `lib/core/constants/economy_config.dart`.

### Character Level Curve (`CharacterCurve`)

- **XP per level:** `1,000 XP`
- **Maximum level:** `60`
- **Stages (every 10 levels):**

| Levels | Stage | Chess Piece |
| --- | --- | --- |
| 1 – 10 | `Pawn` | Pawn |
| 11 – 20 | `Knight` | Knight |
| 21 – 30 | `Strategist` | Bishop |
| 31 – 40 | `Fortress` | Rook |
| 41 – 50 | `Sovereign` | Queen |
| 51 – 60 | `King` | King |

### Skill Level Curve (`SkillCurve`)

Skills use a quadratic progression with `skillLevelCostFactor = 100`:

```text
totalXpForLevel(L) = 100 * (L - 1) * L / 2
xpRequiredForNextLevel(L) = 100 * L
```

Examples:
- Level 1 → Level 2: `100 XP` (total `100`)
- Level 2 → Level 3: `200 XP` (total `300`)
- Level 2 at `124 / 200` = `100 + 124 = 224` total skill XP

---

## 4. Idempotent Points Ledger

Every XP grant is recorded as an immutable ledger entry in `PointsRepository` keyed by an `idempotencyKey`.

- **`PointsService.award(...)`** validates:
  - `skillXp >= 0` and `characterXp >= 0`, not both zero
  - `weight` must be `1`, `2`, or `3`
  - `idempotencyKey` must be non-empty
  - `skillId` is required whenever `skillXp > 0`
- **`PointsService.rebuild()`** recomputes `totalCharacterXp` from the ledger entries on startup, ensuring the summary always matches the source of truth.
- Duplicate calls with the same `idempotencyKey` and identical payload are safely ignored.

---

## 5. Attention & Focus System

- Starts at `100%` (range `0–100%`).
- Daily decay: **`-20%` at `06:00` local time**.
- Cognitive recovery thresholds:
  - **Stroop Effect / Schulte Table:** `5 min` → `+10%`
  - **Chess Play / Training:** `10 min` → `+10%`

---

## 6. Overlay Priority Queue

Celebration overlays (`LevelUpOverlay`, `GoalCompleteOverlay`) and time-sensitive reminders (`EyeBreakOverlay`) share a single `OverlayQueue`.

- Normal overlays wait their turn in FIFO order.
- When an eye break triggers, it invokes `onPriorityRequest()` on the active celebration overlay, closes it cleanly using a `routeActive` guard, and presents the eye break immediately without racing navigation pops.

---

## 7. Design System (V11.4 Editorial)

- **Dark Palette:** Deep obsidian surfaces (`#0B0C0E`, `#101114`, `#17181B`) with restrained warm gold accents (`#C5A36D`, `#E5C88F`).
- **Light Palette:** Warm ivory surfaces (`#F4EFE6`, `#FBF8F2`) with bronze-gold accents (`#936D38`).
- **Typography:** `IBM Plex Sans Arabic` for UI copy and `Playfair Display` for editorial headlines.

---

## 8. Testing

The repository includes an automated test suite under `test/`:
- **`test/architecture_test.dart`** — verifies architectural boundaries.
- **`test/core/domain/`** — unit tests for progression curves and business rules.
- **`test/core/services/`** — concurrency, session recovery, migration, and overlay queue tests.
- **`test/core/theme/` & `test/core/widgets/`** — accessibility, lifecycle, and widget tests.
- **`test/features/`** — controller and feature behavior tests (Eye Break, Focus, Plan, Profile, Report, Skills, Business).
