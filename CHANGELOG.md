# Changelog

All notable changes to this project should be recorded here.

## Policy

- Update `## Unreleased` in every PR that changes app behavior, runtime flows, local storage, printing, navigation, permissions, or release artifacts.
- Docs-only or comment-only changes can skip the changelog.
- Keep entries short and user-facing when possible.
- Group entries under `Added`, `Changed`, `Fixed`, `Docs`, or `Internal`.

## Unreleased

### Added

- CI workflow for analyze, codegen, and tests.
- POS local persistence tests, checkout resilience tests, and print coordinator tests.
- Project docs, feature READMEs, release checklist, and PR template.

### Changed

- POS page, print module, navigation policy, theme studio, and reports were split into clearer responsibility boundaries.
- Shared retry/error feedback patterns now align across POS, printing, and reports.
- POS catalog now uses cached-first loading, earlier catalog prefetching, and cart stock warnings before checkout.
- POS catalog now respects the selected warehouse for visible stock items and uses the selected price list for displayed item rates.
- POS cart checkout now opens the payment sheet directly when user information is already complete.
- POS payment sheet now shows customer email and phone when those values are available.
- Re-tapping the POS footer tab now reopens the POS user information sheet for quick edits.
- Customer create/edit now supports email and phone number fields in addition to default price list.
- POS user information now shows a loading state while customer-linked price list, email, and phone details are being refreshed.
- POS item list now shows an inline loading state while visible items are being refreshed in the background.

### Fixed

- Shared barcode scanning now shows retry and permission guidance for item, sales, and purchase flows, and item list scanning reports when no barcode match is found.

### Internal

- Standardized `AUTH`, `POS`, `PRINT`, and `REPORT` trace logging for easier diagnostics across runtime flows.
