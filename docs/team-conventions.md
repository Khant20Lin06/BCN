# Team Conventions

This document defines the default engineering and QA conventions for this repo.

## 1. PR Rules

Every PR should:

- describe the change clearly
- list verification steps that were actually run
- call out risky areas
- mention migration/setup impact when relevant
- update `CHANGELOG.md` when runtime behavior changes

Template:
- [.github/pull_request_template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.github/pull_request_template.md)

## 2. Changelog Policy

Update [CHANGELOG.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/CHANGELOG.md) when a PR changes:

- app behavior
- navigation or permission flow
- POS flow
- printing flow
- reports behavior
- local DB / secure storage behavior
- release/build behavior

Changelog can be skipped for:

- docs-only edits
- comments only
- test-only refactors with no behavior change

CI currently enforces `CHANGELOG.md` updates for runtime-impact file changes.

## 3. Release Checklist Usage

Before merging a risky PR or cutting a build, use:

- [docs/release-checklist.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/release-checklist.md)

For normal PRs, engineers should complete only the checklist sections relevant to the changed area.

Example:

- POS-only PR: auth + POS + printing if checkout success flow changed
- reports-only PR: reports section only
- theme-only PR: theme section only

## 4. QA Ownership

The engineer opening the PR is responsible for:

- first-pass local verification
- filling in PR verification notes
- identifying affected smoke-test areas

QA or reviewer is responsible for:

- validating the claimed smoke-test scope is reasonable
- asking for deeper regression checks when risk is high

## 5. Preferred Verification Language

Write verification as concrete commands and flows, for example:

- `dart analyze`
- `flutter test`
- login as cashier and confirm landing on POS
- POS add-to-cart -> checkout -> submit
- Sales Invoice print -> choose format -> system print dialog opens

Avoid vague statements like:

- tested
- works fine
- checked locally

## 6. Release Notes Convention

PRs should include one of these:

- a short user-facing release note
- `internal-only / no user-facing change`

This keeps `CHANGELOG.md` and release summaries easy to assemble later.
