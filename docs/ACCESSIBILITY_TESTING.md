# Accessibility testing

This document is the repeatable verification contract for [PRD-028, Accessibility Foundations](PRDS/PRD-028-accessibility-foundations.md), tracked in issue [#131](https://github.com/melusi-k/Feed-Good/issues/131). It covers Stage 3: reproducible procedures, the manual checks for the critical journeys, and the automated accessibility audits that run in CI.

Automated checks complement, but do not replace, human testing with assistive technologies. No WCAG 2.2 AA or other formal conformance is claimed from the procedures in this document.

## Critical journeys

The agreed critical journeys, matching the parent issue:

1. First launch and onboarding.
2. Add a plant and view its detail.
3. View and complete a care task.
4. Create and read a journal entry.
5. Settings and data portability (export).

## Automated audits in CI

### What runs

`FeedGoodUITests/AccessibilityAuditUITests.swift` runs `XCUIApplication.performAccessibilityAudit(for:)` on two stable screens in the required `ios-validation` lane (workflow `.github/workflows/ios-ci.yml`):

- The Today screen in its default empty state.
- The shared Profile sheet in its default state.

Both launch with `FEEDGOOD_UI_TESTING` (in-memory store), so the audits need no seed data and produce the same screens on every run.

### Selected audit types and why

The audits use a deliberately narrow, deterministic subset of `XCUIAccessibilityAuditType`:

- `sufficientElementDescription` â every meaningful element exposes readable text for VoiceOver.
- `textClipped` â no visible text is truncated at the default content size.
- `hitRegion` â interactive elements meet the minimum interaction target size.

Excluded, with the manual route that covers each instead:

- `traitCollection` (Dynamic Type audit): the audit repeatedly relayouts at several content sizes and is slow and sensitive to OS-version layout shifts. Dynamic Type is verified manually per journey (below) and guarded in review by the AGENTS.md rule against forced font sizes.
- `contrast`: automated contrast scoring on the central colour theme is assessed manually in light and dark appearance (below) so a single theme decision is reviewed once by a person, not re-litigated per pixel by a heuristic.
- `elementDetection`: finds meaningful content that is not exposed to assistive technologies at all, which label checks on already-exposed elements cannot see. Unexposed content is covered manually: the VoiceOver checklist per journey (below) surfaces anything a screen reader cannot reach.

### Evaluation of XCTest/XCUITest audit support

`performAccessibilityAudit` ships in XCTest since Xcode 15 and runs on the CI environment (`macos-26` runners, `xcode-version: latest-stable`). The throwing form records each finding as a test issue, so an audit regression fails the required check exactly like any other assertion. Findings are deterministic only when the audited screen is static and seeded state is fixed; that is why the automated scope is two default-state screens, and why anything animated, permission-gated or camera/Photos-dependent stays manual.

### Limits of the automated checks

- Two screens are covered, not every journey. Widening coverage is follow-up work under Stage 3 and must stay deterministic.
- A pass means no findings in the selected audit types on those screens. It is not evidence of VoiceOver behaviour, focus order, rotor content, or larger-text layout.
- No audit finding may be suppressed to keep the lane green. A real finding is a real issue: fix it, or file it with severity per the parent issue.

## Manual procedures

Record manual evidence separately from CI results: as an issue comment naming the build or commit, device or simulator, iOS version, and the settings used. Simulator evidence and physical-device evidence are recorded separately.

### Reproducible simulator setup

1. Run the app from Xcode on any recent iPhone simulator, or attach to the CI simulator build.
2. Appearance: `xcrun simctl ui booted appearance dark` and `... light` to switch the simulated device. Reset any in-app appearance override to System first (Settings tab in the app), because the in-app override wins over the simulator setting.
3. Larger Text: in the simulator open Settings > Accessibility > Display & Text Size > Larger Text and move the slider, including the largest accessibility size.
4. Reduce Motion and Increase Contrast: Settings > Accessibility > Motion / Display & Text Size on the simulated device.
5. Accessibility Inspector (Xcode > Open Developer Tool > Accessibility Inspector): run its Audit on each screen of the journey and inspect the element tree for labels, traits and navigation order. The simulator cannot run VoiceOver itself; VoiceOver evidence requires a physical device.

### Manual VoiceOver checklist (physical device)

Enable VoiceOver (Settings > Accessibility > VoiceOver). For each critical journey:

- Every control announces a meaningful label and, where relevant, a value and a hint. No element is announced only as "button".
- Focus order matches reading order: title, primary content, primary action, secondary actions.
- Image-labelled controls (icons) announce their text alternative.
- Completion of an action (task marked done, journal entry saved, export finished) is announced or the resulting state is reachable without sighted confirmation.
- Sheets and dialogs move focus in on presentation and return focus to the invoking control on dismissal.

### Manual Dynamic Type checklist

At the default size and the largest accessibility size, for each critical journey:

- No text is truncated or overlapping; primary actions remain visible and tappable.
- Rows and cards grow rather than clip; no fixed-height container cuts off content.
- The app remains usable end to end at the largest size without horizontal scrolling on the primary content.

### Appearance, contrast and motion checklist

- Light and dark appearance: text and icons remain legible; the central theme colours keep readable contrast against their backgrounds; state is not conveyed by colour alone.
- Increase Contrast: no information is lost.
- Reduce Motion: non-essential motion is reduced and no content depends on an animation completing.

## Recording and severity

Findings are filed with the `accessibility` label (see `ACCESSIBILITY.md` for the reporting route) and carry: journey, assistive technology or setting, iOS version and device, expected and actual behaviour, severity, and whether the barrier blocks a core journey. Severity levels and release-blocking rules are defined by the parent issue; barriers that block a core journey cannot be silently waived.
