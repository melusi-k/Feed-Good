# Accessibility

Feed Good should be usable and understandable by people with a broad range of abilities. Accessibility is a product requirement, not a final check: it is part of design, implementation, review, testing and release.

This statement is governed by [PRD-028, Accessibility Foundations](docs/PRDS/PRD-028-accessibility-foundations.md) and tracked in issue [#131](https://github.com/melusi-k/Feed-Good/issues/131).

## Platform context

Feed Good is a native iOS app (iOS 18+) built with SwiftUI. It relies on native controls and platform accessibility semantics, not custom overlays or third-party accessibility SDKs. The app is local-first: no accessibility or health information is collected or sent anywhere.

## Current coverage

In place today:

- Engineering review gates in [AGENTS.md](AGENTS.md) require Dynamic Type (no forced font sizes), text labels on image-labelled controls so VoiceOver has something to read, native `Button` controls, and interaction targets of at least 44x44 points.
- Pull-request review asks for accessibility impact and verification on user-facing changes (see `.github/PULL_REQUEST_TEMPLATE.md`).
- Deterministic automated accessibility audits run in the required CI lane on stable default-state screens, with documented scope and limitations (see [docs/ACCESSIBILITY_TESTING.md](docs/ACCESSIBILITY_TESTING.md)). Manual VoiceOver and Dynamic Type procedures for the critical journeys are defined there as well.
- Light and dark appearance are supported, with app colours defined centrally in the design layer.

Not yet done:

- A baseline audit of the critical journeys (first launch and onboarding, add/view a plant, view and complete a care task, create/read a journal entry, and settings and data portability) has not been recorded.
- No manual VoiceOver or Dynamic Type verification evidence has been recorded.
- No formal conformance assessment (for example WCAG 2.2 AA) has been performed, and none is claimed.

## Known limitations

Until the baseline audit is recorded, individual screens may contain undiscovered barriers. Where a barrier is found, it is tracked openly with severity and remediation status rather than silently waived.

## Reporting a barrier

If you hit an accessibility barrier in Feed Good, please [open an issue with the `accessibility` label](https://github.com/melusi-k/Feed-Good/issues/new?labels=accessibility). Where you can, include:

- The journey or screen affected.
- The assistive technology or setting in use (VoiceOver, Dynamic Type size, Reduce Motion, appearance, and so on), plus the iOS version and device.
- What you expected and what happened.
- Any workaround you found.

## How reports are handled

- New `accessibility` issues are triaged with a severity, the affected journey and the assistive-technology context.
- A barrier that blocks a critical journey gets an explicit severity and release-risk review; it is not silently waived.
- Remediation ships through focused issues and PRs, with manual verification evidence recorded separately from CI results.

## Claim discipline

This statement distinguishes what is implemented, what is covered by automated tests, what has been manually verified and what has been independently assessed. Where this document and the evidence disagree, the evidence wins and the document is corrected.
