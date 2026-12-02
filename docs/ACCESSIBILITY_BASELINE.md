# Accessibility baseline (PRD-028 Stage 1)

This records the starting point for [PRD-028, Accessibility Foundations](PRDS/PRD-028-accessibility-foundations.md), tracked in issue [#131](https://github.com/melusi-k/Feed-Good/issues/131). It is a baseline, not an assessment. No WCAG 2.2 AA or other formal conformance is claimed.

Method and date: static review of the SwiftUI source on `main` at commit `a1bcdfa` (2 December 2026), plus the automated audits described in [ACCESSIBILITY_TESTING.md](ACCESSIBILITY_TESTING.md). Nobody has yet run VoiceOver, larger Dynamic Type sizes, Increase Contrast or Reduce Motion against the app for this baseline. Every row below says which of those evidence types it rests on, so that no row reads as manually verified when it is not.

## Evidence levels

Each finding and each journey cell uses one of these labels, matching the claim discipline in `ACCESSIBILITY.md`:

- **Implemented**: the code does it (read in source).
- **Automated**: covered by a deterministic CI audit.
- **Manual**: a person checked it with the assistive technology or setting. Record the build, device or simulator, and iOS version.
- **Independent**: assessed by an outside party. None yet.

## Critical journeys: current evidence

| Journey | VoiceOver | Dynamic Type | Light and dark | Contrast | Reduce Motion | Focus and reading order | Touch targets |
| --- | --- | --- | --- | --- | --- | --- | --- |
| First launch and onboarding | Not yet verified | Finding F1 | Not yet verified | Not yet verified | Finding F3 | Not yet verified | Implemented (44x44 frame on the page controls) |
| Add a plant and view detail | Not yet verified | Finding F1 | Not yet verified | Not yet verified | Not yet verified | Not yet verified | Not yet verified |
| View and complete a care task (Today) | Automated: Today default state has no description or hit-region findings | Finding F1, F2 | Not yet verified | Not yet verified | Implemented (Today observes Reduce Motion) | Not yet verified | Automated for the default state only |
| Create and read a journal entry | Not yet verified | Finding F2 | Not yet verified | Not yet verified | Not yet verified | Not yet verified | Not yet verified |
| Settings and data portability | Not yet verified | Not yet verified | Not yet verified | Not yet verified | Not yet verified | Not yet verified | Not yet verified |

"Not yet verified" means no evidence exists, not that the behavior is good or bad. The manual procedures to fill in each cell are in `ACCESSIBILITY_TESTING.md`.

## Findings

All findings come from reading the source. File and line references are at `a1bcdfa`. Severity follows the levels defined below. F2 needs manual confirmation on a device before remediation is scoped.

### F1. Fixed-size fonts do not follow Dynamic Type (High)

`.font(.system(size:))` is used 57 times across the UI. A fixed point size does not scale with the user's text size. This conflicts with the rule in `AGENTS.md` ("No forced font sizes; Dynamic Type everywhere"). Counts by file:

- `Features/Today/TodayView.swift`: 27
- `Features/Today/GardenReflectionView.swift`: 15
- `Features/Plants/PlantDetailView.swift`: 5
- `Features/Today/DailyMomentsView.swift`: 4
- One each in `FeedGoodNavigation.swift`, `GrowthComparisonView.swift`, `OnboardingFlowView.swift`, `PlantPhotoView.swift`, `ProfileAvatarView.swift` (the avatar uses `@ScaledMetric`, so it scales) and `RecentJournalView.swift`.

Several are decorative icons or small badges, and some of those are acceptable. Body-level text such as `GardenReflectionView.swift:32-65` and `DailyMomentsView.swift:16-34` is not. Core journeys affected: Today (care tasks), plant detail, onboarding. Evidence: **Implemented** (source). Not yet checked at a large accessibility size.

### F2. Fixed-height containers and single-line limits may clip at large text sizes (Medium, unconfirmed)

Fixed frames sit around text-bearing views, for example `TodayView.swift:409` and `:438` (142 x 112 cards) and `:256` (45 pt height), with `lineLimit(1)` on `TodayView.swift:284`, `:416`, `:420`. At larger text sizes these can truncate or clip. Not yet checked at a large size. Evidence: **Implemented** (source).

### F3. Onboarding page change always animates (Low)

`OnboardingFlowView.swift:114` uses `withAnimation(.easeInOut)` to change the page without reading `accessibilityReduceMotion`. The files that do read it are `FeedGoodNavigation.swift`, `FeedGoodTabs.swift` and `TodayView.swift`. Whether the system softens this transition was not checked. Evidence: **Implemented** (source).

### What is not covered by any finding yet

VoiceOver labels, hints, order and rotor behavior; contrast of the central theme in light, dark and Increase Contrast; Reduce Motion beyond the files named above; touch-target sizes of interactive controls outside the two audited default screens; and every state not reachable from those screens. These are unverified, not clean.

## Analytics, streak and insight surfaces (PRD-024 Phase 5, #195)

Method and date: static review of the SwiftUI source on `main` at commit `dfd0400` (2 December 2026). Files read: `Features/Plants/PlantScheduledCareAnalyticsView.swift`, `Features/Plants/PlantInsightsView.swift` and the Garden Care Streak section of `Features/Profile/ProfileView.swift`. Nobody has run VoiceOver, larger Dynamic Type, Increase Contrast or Reduce Motion on these screens, so this section records what the code does and what is still unverified. It is not a pass.

| Surface | VoiceOver | Dynamic Type | Contrast | Reduce Motion |
| --- | --- | --- | --- | --- |
| Scheduled care analytics (plant) | Not yet verified | Implemented: semantic text styles only | Finding A2 | No animation in the view |
| Care consistency rows (per-task streaks) | Implemented: each row is one combined element | Implemented: semantic text styles only | Finding A2 | No animation in the view |
| Plant insights | Finding A1 | Implemented: semantic text styles only | Finding A2 | No animation in the view |
| Garden Care Streak (Profile) | Implemented: section label has the header trait | Implemented: semantic text styles only | Not yet verified | No animation in the view |

What the code does today (Implemented, read in source):

- None of the three files uses `.font(.system(size:))`, so these surfaces follow the user's text size (see F1 for the rest of the app).
- Figures are plain text and `LabeledContent` rows. Meaning is never carried by colour or an icon alone, and there is no chart.
- Navigation rows use `NavigationLink`, which exposes one element per row. Care consistency rows use `accessibilityElement(children: .combine)`.
- The Garden Care Streak section label has the header trait. Decorative chevron and arrow images in the Profile card are hidden from VoiceOver.

### A1. Record identifiers are read aloud in full (Medium, unconfirmed)

Opportunity rows show `Opportunity <full UUID>` and `Care record <full UUID>` (`PlantScheduledCareAnalyticsView.swift`, `recordRow`). Insight rows show `Journal record <8 characters>` for each source record (`PlantInsightsView.swift`, `sourceRecordLabel`). The text exists so a person can trace a figure to its source record. For a VoiceOver user a 36-character UUID is long and carries no meaning. Rows on an archived plant are not wrapped in a `NavigationLink`, so each line is a separate element, which makes the row longer to traverse. Needs a VoiceOver check on a device before deciding on a remedy, because hiding the text would also remove the traceability it provides.

### A2. Identifier lines use the tertiary colour at the smallest size (Medium, unconfirmed)

The identifier lines use `.caption2.monospaced()` with `.foregroundStyle(.tertiary)` (`PlantScheduledCareAnalyticsView.swift` and `PlantInsightsView.swift`). Tertiary text on the app background may fall below 4.5:1 contrast in light or dark appearance, and with Increase Contrast on. Not measured.

### What is not covered

VoiceOver reading order and labels on all four surfaces, the largest accessibility text size on the `LabeledContent` rows and segmented range picker, contrast in light, dark and Increase Contrast, and the automated audit. The CI audit (`AccessibilityAuditUITests`) only covers the Today default state and the default Profile sheet, so none of these seeded screens has an automated audit. Widening it needs deterministic seeded data and is Stage 3 follow-up work.

### Manual evidence still owed for #195

Follow the Dynamic Type and VoiceOver checklists in `ACCESSIBILITY_TESTING.md` on these screens, record the build, device and iOS version as an issue comment on #195, then rate A1 and A2. The #195 accessibility box stays unticked until that evidence exists.

## Severity levels and release rules

These apply to every accessibility finding, filed with the `accessibility` label:

| Severity | Meaning | Release rule |
| --- | --- | --- |
| Critical | A person using an assistive technology cannot complete a critical journey (for example an unlabeled primary action, or a control VoiceOver cannot reach). | Blocks release. Cannot be waived. |
| High | The journey can be completed but only with serious difficulty or a workaround (for example text that ignores the user's text size on a core screen). | Blocks release unless the owner records an explicit acceptance with rationale, owner and follow-up issue. |
| Medium | A barrier with a reasonable workaround, or a likely barrier not yet confirmed. | Tracked. Does not block release. Needs a follow-up issue. |
| Low | A minor inconvenience or polish issue. | Tracked. Does not block release. |

A finding that blocks a core journey always gets an explicit severity and a release-risk review. It is never waived silently. Confirmed findings in the agreed journeys become focused child issues under #131 (Stage 4).

## Reporting route and ownership

- Route: anyone can [open an issue with the `accessibility` label](https://github.com/melusi-k/Feed-Good/issues/new?labels=accessibility). The expected content is listed in `ACCESSIBILITY.md`. That route exists and is documented.
- Ownership: the repository owner triages new `accessibility` issues, assigns a severity from the table above and decides on release-blocking acceptance. The owner has not yet confirmed this assignment or a response-time commitment, so none is promised here. That confirmation is an open item for Stage 1.

## Open items for Stage 1

- Run the manual checks in `ACCESSIBILITY_TESTING.md` for each critical journey and record the evidence as issue comments naming the build and device. VoiceOver needs a physical device.
- Confirm F1 to F3 on a device or simulator and rate them.
- Owner confirms the reporting-route ownership above.
