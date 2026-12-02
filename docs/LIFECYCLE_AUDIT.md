# Lifecycle Audit — PRD-027 Stage 1 (baseline and contract audit)

**Issue:** #114 (PRD-027 parent — User Lifecycle & Meaningful Engagement)
**Audited ref:** `main` @ `8a29d7ccc0635e312ad0a5b2cd5ceacf2868b58a`
**Date:** 2026-12-02
**Type:** Audit record. No product code changes; no schema, store or migration changes.

## 1. Scope and method

This audit covers the Stage 1 boxes of #114:

1. Audit current `main` against PRD-026 and PRD-001–010 plus relevant later PRDs.
2. Map each lifecycle stage to existing screens, models, coordinators and tests.
3. Record shipped behavior separately from verified gaps.
4. Confirm the first-care definitions against the current UX.
5. Review existing care analytics / streak / health-conclusion work against PRD-027's non-gamification and evidence rules.
6. Decide whether additional return guidance is needed.

Method: source inspection of `main` (views, models, services, tests) against the PRD texts in `docs/PRDS/`. Every statement below names the file that evidences it. Automated test evidence comes from the required CI workflow; no manual simulator or device evidence is claimed here.

## 2. Lifecycle stage → surface map

PRD-027 defines six lifecycle stages. Each maps to shipped surfaces as follows.

| # | Lifecycle stage | Screens | Models / services | Tests |
| --- | --- | --- | --- | --- |
| 1 | Discover and understand | `OnboardingFlowView` (PRD-026), `WhatsNewView` | `AppLaunchFlow`, `AppLaunchStateStore` decide onboarding / What's New eligibility | `AppLaunchFlowTests`, `AppLaunchStateStoreTests`, `AppLaunchStateStorePersistenceTests`, `OnboardingContentTests`, `OnboardingUITests`, `WhatsNewUITests` |
| 2 | Start: explore or save first plant | `AddPlantView`, `PlantListView`; onboarding "Explore first" handoff (`OnboardingFlowView`) | Plant model and persistence (PRD-001) | Plant persistence and model suites |
| 3 | Establish care | `PlantCareView` (care routine) | `CareTask` model; reminders owned by PRD-003 (`CareReminders`, `CareNotificationRouting`) | Care routine / task suites |
| 4 | Experience value | `TodayView` (care completion), `JournalView`, `PlantStoryView`, `PlantInsightsView` | `CareRecorder` writes `CareEvent`; journal entry models (PRD-004) | `TodayCareTests`, `TodayScreenUITests`, journal suites |
| 5 | Build confidence and return | `TodayView` due / upcoming / overdue derived from records; empty states ("Your garden is waiting", "Nothing due today") | Today projections from authoritative care records; `QuietPeriod` (PRD-020) | `TodayCareTests`, `TodayScreenUITests` |
| 6 | Deepen the relationship | `GrowthReviewView`, `GrowthComparisonView` (PRD-012), `JournalView`, `PlantStoryView`, `GardenReflectionView` (Weekly Garden Reflection, PRD-013), Feed Good Moments on Today (PRD-006) | Growth and reflection derivations over existing records | PRD-012 / PRD-013 / PRD-024 suites |

## 3. Shipped behavior vs verified gaps

### Shipped and verified in source

- First-run onboarding and What's New exist and are gated by `AppLaunchFlow` / `AppLaunchStateStore` (PRD-026). There is exactly one `WhatsNewView`; no duplicate What's New surface exists. A fresh install does not show What's New.
- "Explore first" (`OnboardingFlowView`) dismisses onboarding and lands on the normal app tabs with no plant required, matching PRD-026.
- Care setup and completion exist: `CareTask` (enabled) persists a care routine; `CareRecorder.complete` validates (archived plant, disabled task) and inserts a `CareEvent`.
- Today derives due / upcoming / overdue from authoritative records; empty states are action-oriented with no guilt framing.
- Return surfaces that present the user's history (Plant Story, Journal, Growth Review, Growth Comparison, Weekly Garden Reflection) derive from the user's existing records; no separate activity ledger exists. Feed Good Moments (PRD-006) work differently: `DailyMoments` selects bundled, versioned reflection and care-tip copy by local date, independent of the user's records, with per-item source and review metadata.
- Local reminders are optional, user-controlled and task-derived (PRD-003 ownership preserved).

### Verified gaps

- **Care Guide (owned by PRD-008).** PRD-027 lists Care Guide among its primary surfaces and related authority, but no Care Guide feature exists in source (no `CareGuide` view, model or service). PRD-008's own status is "Implementation in progress; editorial approval is a release gate." This is recorded as a verified gap **owned by PRD-008**, not a PRD-027 implementation defect. PRD-027 Stage 4 (relationship continuity across Care Guide) stays blocked on PRD-008 delivery.
- No other lifecycle stage lacks a shipped surface. Stages 1–6 each map to existing screens and tests per section 2.

## 4. First-care definitions — confirmed

Confirmed against current source:

- **Care setup** = a saved, enabled `CareTask`. `CareRecorder.complete` refuses disabled tasks (`CareRecorderError.taskDisabled`), so only enabled tasks participate in care completion.
- **First completed care** = a recorded `CareEvent`, inserted by `CareRecorder.complete(_:note:at:in:calendar:save:)` (`FeedGood/Models/CareTask.swift`).

No milestone flags are persisted anywhere. The only time-derived lifecycle-adjacent record found is `QuietPeriod.activatedAt`, which is a domain record owned by PRD-020, not an activation or engagement flag. This matches the issue's boundary: first plant saved, first care routine saved and first care event recorded remain design/test milestones only.

## 5. Non-gamification and evidence-rules review

Reviewed the existing care analytics, streak and insight work against PRD-027's non-gamification boundary and PRD-013:

- `PlantInsightsView`: "These statements come only from your journal records for this plant. They describe what you recorded; they are not a plant-health or care score."
- `PlantScheduledCareAnalyticsView`: "A record of scheduled care for this plant. These figures describe your saved records; they are not a plant-health or habit score."
- `PlantStoryView`: "These are your records, not a plant-health assessment."
- `JournalView` observation prompt: "Optional observation, not a plant-health assessment."
- `ProfileView` shows "Garden Care Streak" as descriptive runs of recorded care only.
- `GrowthReviewView` states that no measurement, health score or diagnosis is derived.
- `PlantScheduledCareAnalyticsView` ships a "Completion rate" section: a percentage of completed-or-overdue scheduled care opportunities for the selected period. The footer states the denominator and window rules, and the view carries its standing "not a plant-health or habit score" disclaimer. It is a per-plant record of scheduled care, framed as descriptive analytics rather than an engagement or retention score; as shipped it is consistent with PRD-024 and PRD-027's evidence rules.

No other scores, badges, rankings, progress percentages or pressure-based retention copy were found. Language scan found no missed / neglect / forgot / catch-up / guilt copy. No persisted activation flag, engagement score, lifecycle-stage state or duplicate activity ledger exists. The existing analytics and streak surfaces are compliant with the non-gamification and evidence rules as shipped.

## 6. Return guidance decision — no new UI

Decision: **no additional return guidance UI is needed.**

Rationale: Today already presents accurate current state (due / upcoming / overdue) derived from authoritative records, with action-oriented empty states and no synthetic backlog or guilt copy. Plant Story, Journal, Growth Review and Weekly Garden Reflection give returning users context from their own records. This satisfies stage 5 (build confidence and return) with existing surfaces, which is the issue's stated default.

## 7. Boundaries respected

This audit introduces no account, cloud sync, remote analytics, attribution SDK, telemetry upload, cross-user cohort tracking or location collection; no persisted lifecycle stage, activation flag, engagement score or activity ledger; no streaks, scores, badges, rankings or pressure-based retention; no new top-level tab; no changes to any feature PRD's domain behavior.

## 8. Follow-ups

- Care Guide gap is tracked under PRD-008; no child issue is proposed from this audit since the gap already has an owning PRD with an open implementation status.
- Stage 2 (activation journey verification) proceeds as test work under #114; it needs no product decision from this audit.
