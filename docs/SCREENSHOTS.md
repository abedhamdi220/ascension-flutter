# Screenshot Catalogue

This catalogue documents the twelve application screenshots supplied for the Ascension repository. Images are kept as WebP files under `docs/assets/screenshots/` to keep the repository footprint small while preserving portrait-screen detail. The README uses a separate editorial overview assembled from four of these real captures.

> **Privacy and example state:** Screenshots are visual references captured from a running app. The public copies of the Home and onboarding profile captures in this pack have personal values blurred. Names, dates, selected activities, focus values, XP, levels, and business totals represent captured runtime state; they must not be described as fixed defaults or guaranteed initial values. When replacing these images with new captures, anonymize personal values before publishing.


## Visual overview

![Ascension visual overview showing Home, Foundation, Profession, and Business](assets/screenshots/overview/ascension-overview.jpg)

The overview is a composition of genuine app screenshots, not a mock UI. The Home and onboarding profile images in this public documentation pack have personal values blurred; the app UI itself is otherwise preserved.

## Onboarding

### 1. Introduction

The opening slide introduces the guiding idea: real-life development is the game.

![Onboarding introduction](assets/screenshots/onboarding-01-intro.webp)

### 2. Profile details

The profile step collects the display name and date of birth and explains where those details appear on Home.

![Onboarding profile details](assets/screenshots/onboarding-02-profile.webp)

### 3. Progression explanation

The final slide explains the ten-minute base practice block, character-level XP threshold, and 60-level Pawn-to-King journey.

![Onboarding progression explanation](assets/screenshots/onboarding-03-progression.webp)

## Main application screens

### Splash screen

The branded loading screen displayed while the application is starting.

![Ascension splash screen](assets/screenshots/splash.webp)

### Home dashboard

The main overview: character stage, XP progress, attention state, four development pillars, and daily performance.

![Home dashboard](assets/screenshots/home-dashboard.webp)

### Foundation overview

The physical-development area and its five visible core skills.

![Foundation overview](assets/screenshots/foundation-overview.webp)

### Profession picker

The professional-path selection screen. The screenshot displays six curated paths.

![Profession picker](assets/screenshots/profession-picker.webp)

### Profession skill groups

An example Programmer skill area with grouped skills, per-skill levels, and progress indicators.

![Programmer profession skills](assets/screenshots/profession-skills-programmer.webp)

### Business overview

The business dashboard showing its financial summary and the empty-project state.

![Business overview](assets/screenshots/business-overview.webp)

### Plan overview

The Plan empty state and its Add New Goal entry point.

![Plan overview](assets/screenshots/plan-overview.webp)

## Focus workflows

### Spend Focus

Activity selection, duration choices, and the attention preview before starting a focus-spend session. The figures visible here belong to the captured example.

![Spend Focus](assets/screenshots/focus-spend.webp)

### Recover Focus

The recovery activity list for Schulte, Stroop, and chess, with the thresholds displayed by the app.

![Recover Focus](assets/screenshots/focus-recover.webp)

## Asset naming convention

Use stable, feature-oriented names when adding future screenshots:

```text
docs/assets/screenshots/
├── onboarding-01-intro.webp
├── onboarding-02-profile.webp
├── onboarding-03-progression.webp
├── splash.webp
├── home-dashboard.webp
├── foundation-overview.webp
├── profession-picker.webp
├── profession-skills-programmer.webp
├── business-overview.webp
├── plan-overview.webp
├── focus-spend.webp
└── focus-recover.webp
```

When replacing a screenshot, update its description and alt text in this file and in the root README gallery. Avoid adding screenshots that contain private user information unless that information has been intentionally anonymized and approved for publication.
