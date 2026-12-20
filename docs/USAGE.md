# Usage Guide

Ascension is built around a simple daily loop: **train your skills, protect your focus, complete your plan, and watch your chess stage evolve.**

---

## Daily Loop

1. **Check Home**
   Review your current level, stage (`Pawn` → `King`), XP progress bar, attention meter, and daily performance status.

2. **Train Skills (`Foundation` & `Profession`)**
   - **Foundation** holds your core physical pillars (Muscles, Tendons, Heart, Cardio, Flexibility).
   - **Profession** lets you pick a career path, organize characteristics (such as *Communication* or *Language*), and grow skills inside skill trees.
   - Start a timed **Skill Session** to earn both Skill XP and Character XP.

3. **Manage Focus (`Spend` & `Recover`)**
   - Use **Spend Focus** when doing deep work.
   - Use **Recover Focus** with quick cognitive resets (Stroop / Schulte for 5 min, or Chess for 10 min) to restore `+10%` attention.
   - Keep in mind attention decays by `-20%` each day at `06:00` local time.

4. **Track Goals (`Plan`)**
   - Create goals with target dates and priorities, attach daily tasks, and earn an **Achievement Badge** when a goal reaches completion.

5. **Log Projects (`Business`)**
   - Create projects and record income/expense transactions to track net progress locally.

6. **Review Progress (`Profile`, `Achievements`, `Statistics`, `Daily Reports`)**
   - Check your streak, unlocked achievements (locked cards appear dimmed until earned), long-term statistics, and daily report ratings.

---

## Tips

- **Backup & Data:** Because Ascension is 100% offline-first, uninstalling the app or clearing app storage removes local Hive data.
- **Release Builds for Daily Use:** Install a `--release` APK rather than running `debug` for smoother animations, smaller size, and lower battery usage.
- **Seeding Data Safely:** Any temporary test seed placed in `SeedService` should use a unique `idempotencyKey` and be removed before sharing or publishing the app.
