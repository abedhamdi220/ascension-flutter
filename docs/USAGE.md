# Ascension Usage Guide

Ascension is organized around a repeatable personal-development loop: choose an area to improve, spend focused time practising it, plan concrete actions, and review the progress recorded by the app. The home dashboard brings the main indicators together; the bottom navigation gives access to Home, Foundation, Profession, Business, and Plan.

This guide describes the workflows represented in the current repository documentation and the supplied application screenshots. Labels and visual details may change between app versions.

## 1. First launch and onboarding

The onboarding flow introduces the app's chess-inspired progression model in three steps:

1. **Introduction:** explains the idea that real-life development is the game.
2. **Profile:** asks for a display name and date of birth. The onboarding screen states that the name and age appear beneath the chess piece on Home.
3. **Progression:** explains the base XP idea, the character-level threshold, and the 60-level journey from Pawn to King.

The first onboarding page offers a Skip action. The profile page also states that replaying the introduction does not change saved information. Treat the name/date values shown in the screenshot as example capture data, not as a preconfigured account.

## 2. Home dashboard

Home is the overview for the current character and the four development pillars. The supplied screen shows:

- the current chess stage and character level;
- accumulated character XP and progress toward the next level;
- the current attention/focus value;
- shortcuts to Spend Focus and Recover Focus;
- progress summaries for Foundation, Profession, Business, and Plan;
- a daily-performance summary.

Use Home to decide what needs attention, then open the relevant area from the navigation bar. Visible XP, level, streak, and attention values depend on the saved device state.

## 3. Foundation: physical development

Foundation groups the app's core physical skills. The current screen shows Muscles, Tendons, Heart, Cardio, and Flexibility, together with each skill's level and progress toward its next skill level.

Use the relevant skill action to enter its development workflow and keep practice attached to the skill being trained. The Foundation overview also displays an overall level and aggregate progress summary.

## 4. Profession: career skills

Profession lets the user select a professional path and organize its skills into characteristics or skill groups. The supplied picker shows six curated examples: Tour Guide, Programmer, Designer, Entrepreneur, Doctor, and Engineer. A selected path opens its professional skill area.

The Programmer screenshot illustrates grouped skills such as Core Programming and Software Engineering. Within a group, the screen shows skill names, skill levels, XP progress, and controls for managing the group or adding a skill. These examples illustrate the structure; they do not limit the user to the exact skill names visible in the capture.

## 5. Timed skill sessions and XP

A skill session records active practice against the selected skill. The base time block is ten minutes (`600` seconds per point in `EconomyConfig`). Active time is accumulated in these blocks; paused time is excluded. Completed blocks are converted into skill XP according to the session's applied weight, while character XP is calculated separately and recorded through the points ledger. The final award can therefore differ from the simple one-point base shown in onboarding.

The onboarding screen presents the simple base rule as one point for ten minutes of active work on the selected skill. The implementation also models session weights and activity bonuses, so the final awarded amount should be read from the session's own completion result rather than assumed from elapsed wall-clock time alone. Spend Focus, Recover Focus, and completing Plan tasks do not award XP by themselves; Plan task points are currently configured as zero.

The progression rules documented by the project are:

- Character progression: 1,000 XP per character level, up to level 60.
- Skill progression: quadratic cost growth. Level 1 to 2 requires 100 XP; level 2 to 3 requires 200 XP; the required amount continues to increase with the current level.

For the detailed formulas and ledger safeguards, see [Architecture & Progression](ARCHITECTURE.md).

## 6. Focus: Spend and Recover

Attention is displayed from 0 to 100. It represents the resource used by the focus workflow; it is separate from skill XP.

### Spend Focus

1. Open Spend Focus from Home.
2. Choose an activity from the list. The activity has a configured attention-loss rate.
3. Select a duration (the supplied screen shows preset durations and a Custom option).
4. Review the before/after attention preview and its calculation.
5. Start the session only after checking the selected activity, duration, and projected result.

The screenshot's selected Instagram activity and its `100 → 64` preview are examples from that capture, not universal defaults. The actual calculation depends on the activity and duration selected by the user.

### Recover Focus

The current recovery rules are:

| Recovery activity | Threshold | Attention gain |
|---|---:|---:|
| Schulte Table | 5 minutes | +10 points (+10%) |
| Stroop Effect | 5 minutes | +10 points (+10%) |
| Chess play | 10 minutes | +10 points (+10%) |
| Chess training/study | 10 minutes | +10 points (+10%) |

The supplied Recover Focus screen shows these activities and their progress timers. Chess Play opens `chess.com/play`; Chess Training opens `lichess.org/study`.

### Daily attention decay

The current implementation subtracts 20 points from the 0–100 attention scale at 06:00 local time each day. This is a fixed 20-point deduction, not a relative 20% reduction of the current value. On the first run, the app records the initial cycle without immediately deducting attention. The value is clamped to the supported 0–100 range.

## 7. Plan: goals and tasks

Use Plan to turn a longer-term outcome into trackable work:

1. Create a goal.
2. Add daily tasks that contribute to the goal.
3. Return to the Plan area to review task completion and goal progress.

The supplied screenshot shows the empty state and the Add New Goal action. It is a genuine empty-state example, not an indication that goals are unavailable.

## 8. Business: projects and transactions

Business is a local tracker for projects and their financial activity. The dashboard summarizes total balance, project count, business level, total revenue, and total expenses. Create a project to begin tracking it, then record the relevant income or expense transactions against the project.

The screenshot shows the initial empty-project state with zero totals. These are example values for an account with no recorded projects or transactions. Business tracking is not presented in the repository as a hosted accounting or payment-processing service.

## 9. Progress review

The repository describes additional progress surfaces for profile information, streaks, achievements, statistics, inventory, and daily reports. Use these views to review recorded activity over time. An achievement or level indicator should reflect the app's saved progress, not the static screenshot examples.

## 10. Local data and safe expectations

Ascension is offline-first and its documented core records are stored on-device with Hive CE and SharedPreferences. The repository does not describe a required user account or a cloud-sync service for this experience.

**Important:** clearing the app's storage or uninstalling it can delete the locally stored progress. Do not assume that a new installation will restore the previous state. Keep a separate backup if your distribution workflow provides one.

## 11. Troubleshooting checklist

- **The dashboard looks different from the screenshots:** compare the app version and saved state first. The screenshots contain example names and progress values.
- **Progress did not increase as expected:** check that the session completed, review active time rather than wall-clock time, and inspect the applied session weight in the completion result.
- **Focus changed by a different amount than expected:** verify the selected activity's configured loss rate, session duration, and the preview before starting.
- **Progress disappeared after reinstalling:** the documented storage is local-first; the repository does not promise automatic cloud restoration.

For build, test, and contribution workflows, see the root [README](../README.md). For implementation details, see [Architecture & Progression](ARCHITECTURE.md).
