# Release policy

The rule for every merge to `main`. It is the owner's policy, not a description of what the workflow happens to do: where the two differ, the workflow changes.

## The policy

1. Every merge to main publishes a release, once that head's own required checks pass, from the same run and the same SHA. Publishing is part of the run that verified it, not a separate later act.
2. No release without a green run on that exact head, and never an older head published in place of a newer one.
3. A head whose run was cut by capacity, or failed, owes a release. The debt is visible in the open, names the head and the run, and is paid as soon as that head is verified. It is never skipped, and never closed by an unrelated later push.
4. Version and build number are computed from the run, never typed by hand. A deliberate version is possible but is the exception, not the path.
5. Releases publish as pre-releases by default, so the newest build never pins itself as Latest ahead of the next one.
6. When a release covers an owed head, the record says which release and which head carried it.
7. The release name and the attached build file are the same name, so a download identifies its build without opening anything. A release named feed-good-v<version> carries feed-good-v<version>.ipa, and no display label renames it on the way down.

## How this repository implements it

### The run that publishes

`.github/workflows/build-ipa.yml` runs on every push to `main`. One run builds, tests, packages the IPA, publishes the pre-release and, when the run is paying a debt, closes the debt. Nothing publishes from a separate later run.

Before it publishes, that run:

- requires the run's own UI test shard job to have succeeded;
- requires a green run of **iOS CI**, **Thread Sanitizer** and **Review rules** on the exact SHA it built, waiting for them when they are still running and failing when any of them is red;
- refuses to publish unless the SHA it built is still the tip of `main`.

The required-check list is the set of checks that decide whether a head is verified. Build IPA's own result is supplied by the run itself. A workflow that is not listed there is not a release gate.

### Version and build number

`project.yml` carries the base `MARKETING_VERSION`. The run stamps the marketing version to `<major>.<minor>.<run_number>` and `CURRENT_PROJECT_VERSION` to the run number, so both are computed by the run and identical for the IPA and its release record. A deliberate product version is possible: set `MARKETING_VERSION` in `project.yml` and bundle the release notes in the same change. That is the exception, not the path.

### The release record

Each release is a pre-release tagged `build-<run_number>`, published with `--prerelease --latest=false`, so the newest build never pins itself as Latest.

The release name is `feed-good-v<version>`, where the version is the stamped marketing version, and the attached build file is `feed-good-v<version>.ipa`. The stamped version carries the run's build number, so the name alone identifies the build. The run refuses to publish if the packaged file and the release name do not match, and the notes name both without relabelling the file.

Its notes also name the head it was built from, the run that verified it, which checks were green, and the main feature.

### Release debt

A head that failed, or whose run was cut by capacity, owes a release.

- `.github/workflows/release-debt.yml` runs when a Build IPA run ends in anything other than success. It opens an issue titled `Release owed for <short sha>` labelled `release-debt`, naming the head, the run, why the head owes, and what pays it. If that head's issue is already open, it adds a comment instead of opening a second one.
- The debt is paid by dispatching **Build IPA** from the Actions tab with `owed_sha` set to the head. That run checks out that exact SHA, requires the same green checks on it, publishes the pre-release, comments on the debt issue naming the release tag, the head and the run, and closes the issue.
- A later push to `main` never closes a debt issue, and a debt is never written off.
- When a release pays a debt, its notes say so: the head it carries, that the head's first run did not publish, and where `main` has moved since. That keeps an older head from reading as a release of the current head.

## What this does not cover

- The IPA is unsigned and is not device-tested. A green release run is automated evidence, not physical-device acceptance.
- Signing, sideloading and App Store submission are outside this path.
