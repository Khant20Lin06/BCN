# BCN Eazy POS — Code Audit Report
## Code Quality | Security | Performance | Architecture | Test Coverage

**Document Type:** Technical Audit Report
**App Version:** 0.4.1
**Audit Date:** 2026-06-04
**Audited By:** BCN Technical Team

---

| Area | Score | Grade |
|---|---|---|
| Code Quality | 6.5 / 10 | C+ |
| Architecture | 7.5 / 10 | B+ |
| Security | 5.5 / 10 | C |
| Performance | 6.0 / 10 | C+ |
| Test Coverage | 5.0 / 10 | C |
| Folder Structure | 8.0 / 10 | B+ |
| Documentation | 8.5 / 10 | A- |
| CI/CD Pipeline | 7.0 / 10 | B |
| **Overall** | **6.8 / 10** | **B-** |

---

## 1. Project Statistics

| Metric | Value |
|---|---|
| Total Dart Files | 341 |
| Total Lines of Code | ~123,923 |
| Feature Modules | 25 |
| Production Dependencies | 32 |
| Dev Dependencies | 10 |
| Test Files | 71 |
| Test-to-Source Ratio | 20.8% |
| Files over 500 lines | 76 (22%) |
| Largest generated file | local_database.g.dart — 8,690 lines |

---

## 2. Folder Structure Assessment

### 2.1 Overall Structure — Score: 8.0/10

```
lib/
├── app/               Navigation, Router, Theme, Bootstrap
├── core/              Shared Infrastructure
│   ├── constants/     API paths, shared keys
│   ├── error/         Exception hierarchy, Failure types
│   ├── feedback/      Toast / snackbar utilities
│   ├── logging/       AppTrace domain logging
│   ├── network/       DioFactory, interceptors, FrappeApiClient
│   ├── permissions/   AppPermissionResolver, PermissionFlags
│   ├── printing/      ESC/POS, PDF, receipt mappers
│   ├── realtime/      Socket.IO wrapper, DoctypeLiveRefreshBinding
│   ├── settings/      SystemSettingsRemoteDataSource
│   ├── storage/       SecureStorageService, Drift LocalDatabase
│   └── widgets/       Shared form components, HoverClear suffix
└── features/          25 Business Feature Modules
    ├── auth/          domain / data / presentation
    ├── pos/           domain / data / presentation
    ├── reports/       domain / data / presentation
    └── [22 others]    Each follows same layer structure
```

### 2.2 Strengths

- Clean Architecture layers (`domain / data / presentation`) per feature
- `core/` properly separates reusable infrastructure from features
- Router, permissions, and navigation centralized in `app/`
- Feature READMEs exist for POS, Sales Invoices, Reports, Theme

### 2.3 Issues

| Issue | File | Severity |
|---|---|---|
| `pos_page.dart` has 14 local state vars — belongs in controller | `features/pos/presentation/pages/pos_page.dart` | Medium |
| `print_action_coordinator.dart` is 1,796 lines in presentation layer | `features/sales_invoices/presentation/controllers/` | Medium |
| `frappe_report_remote_ds.dart` is 2,720 lines — should split per report | `features/reports/data/datasources/` | Medium |
| No shared `presentation/components/` module across features | All features | Low |

---

## 3. Code Quality Assessment

### 3.1 Summary — Score: 6.5/10

| File | Lines | Issue | Severity |
|---|---|---|---|
| `app_permission_resolver.dart` | ~984 | `_fallbackByRole()` is 365 lines, violates SRP | Critical |
| `pos_checkout_flow_controller.dart` | ~700 | `confirmPayment()` is 256 lines, cyclomatic complexity extreme | Critical |
| `local_database.dart` | ~500 | Missing FK constraints, broken migration v6 | High |
| `app_router.dart` | ~1,015 | `resolveAppRedirect()` violates SRP, hardcoded regex patterns | High |
| `frappe_api_client.dart` | ~300 | `getRaw/postRaw` duplicates `get/post` (DRY violation) | Medium |
| `retry_interceptor.dart` | ~60 | Only retries GET; hardcoded backoff values | Medium |

### 3.2 Critical — `confirmPayment()` (256 lines)

- **File:** `lib/features/pos/presentation/controllers/pos_checkout_flow_controller.dart` lines 222–477
- **Problem:** Single method does 6 different jobs: validate cart, validate payment, revalidate prices, create invoice, submit invoice, handle failure
- **Impact:** Impossible to unit test individual stages; any bug affects entire checkout
- **Fix:** Split into `_validatePrerequisites()`, `_resolveProfileDefaults()`, `_revalidateCart()`, `_createAndSubmitInvoice()`, `_handleSubmitFailure()`

### 3.3 Critical — `_fallbackByRole()` (365 lines)

- **File:** `lib/core/permissions/app_permission_resolver.dart` lines 620–984
- **Problem:** 365-line method with nested switch/if, repeated permission structures, hardcoded role name strings
- **Impact:** Adding a new role requires modifying one giant function; no tests possible
- **Fix:** Extract `PermissionMatrix` class, use enum for role names, load from config

### 3.4 High — Missing FK Constraints + Migration Bug

- **File:** `lib/core/storage/local_database.dart` lines 289–293
- **Problem:** Migration v6 adds `email` and `phoneNumber` columns without `.nullable()` — existing carts without these fields fail on read
- **Impact:** App may crash on upgrade from pre-v6 install
- **Fix:** Add `.nullable()` to all addColumn migrations; add FK constraints and indexes

### 3.5 Code Metrics by File Size

| File | Lines | Status |
|---|---|---|
| `purchase_invoice_form_page.dart` | 2,553 | Too large — split needed |
| `sales_invoice_form_page.dart` | 2,231 | Too large — split needed |
| `frappe_report_remote_ds.dart` | 2,720 | Too large — split per report |
| `sales_invoices_controller.dart` | 2,002 | Borderline — review needed |
| `print_action_coordinator.dart` | 1,796 | Too large — split channels |
| `pos_page.dart` | 1,202 | Acceptable if controller extracted |

---

## 4. Security Assessment

### 4.1 Summary — Score: 5.5/10

| Issue | Severity | File |
|---|---|---|
| No password zeroification after login | Critical | `auth_remote_ds.dart` |
| Session cookie stored without TTL validation | Critical | `secure_storage_service.dart` |
| Static report cache not per-user | High | `frappe_report_remote_ds.dart` |
| Server error messages exposed to UI unfiltered | High | `error_interceptor.dart` |
| Cookie/session logging in interceptors | High | `logging_interceptor.dart` |
| No rate limiting on API client | Medium | `dio_factory.dart` |
| Socket.IO no TLS pinning | Medium | `frappe_realtime_service.dart` |
| URL sanitization incomplete (no SSRF guard) | Medium | `frappe_api_client.dart` |
| No CSRF token management | Medium | Network layer |
| `flutter_secure_storage` outdated (v9.2.4 → v10.3.1) | High | `pubspec.yaml` |

### 4.2 Critical — No Password Clearing

- **File:** `lib/features/auth/data/datasources/auth_remote_ds.dart`
- **Problem:** Login password string stays in memory until garbage collection; no explicit zeroification
- **Risk:** Memory forensics tools can extract password from heap dump
- **Fix:** Null out credential variables immediately after API call; use `SecureString` wrapper

### 4.3 Critical — Session Without TTL

- **File:** `lib/core/storage/secure_storage_service.dart`
- **Problem:** Session token stored indefinitely; no expiry timestamp saved; expired sessions reused until manual logout
- **Risk:** Stolen device gives permanent access
- **Fix:** Store `sessionCreatedAt` timestamp; revalidate against server on app resume

### 4.4 High — Static Cache Not Per-User

- **File:** `lib/features/reports/data/datasources/frappe_report_remote_ds.dart` lines 49–62
- **Problem:** `_reportCache` and `_metadataCache` are `static` class fields shared across all user sessions on same device
- **Risk:** User A can see User B's report data on shared devices
- **Fix:** Key cache by `${username}_${reportName}`; clear on logout (partially done in `app_cache_reset_service.dart`)

### 4.5 High — Error Messages Exposed

- **File:** `lib/core/network/interceptors/error_interceptor.dart`
- **Problem:** Raw Frappe server error messages (including DB paths, table names) passed directly to UI
- **Risk:** Information disclosure; attacker learns server internals
- **Fix:** Filter server messages; map known patterns to generic user-friendly strings

### 4.6 Dependency Security Risk

| Package | Current | Latest | Risk |
|---|---|---|---|
| flutter_secure_storage | 9.2.4 | 10.3.1 | High — auth token storage |
| flutter_riverpod | 2.6.1 | 3.3.1 | High — core state management |
| mobile_scanner | 6.0.11 | 7.2.0 | Medium — camera access |
| sentry_flutter | 9.14.0 | 9.21.0 | Medium — crash reporting |
| go_router | 16.3.0 | 17.3.0 | Medium — routing |
| google_fonts | 6.3.3 | 8.1.0 | Low |
| talker_flutter | 4.9.3 | 5.1.17 | Low |

---

## 5. Performance Assessment

### 5.1 Summary — Score: 6.0/10

| Issue | Severity | File |
|---|---|---|
| POS page has 14 state vars — full rebuild on every setState | Critical | `pos_page.dart` |
| `_reportCache` unbounded growth — no eviction policy | Critical | `frappe_report_remote_ds.dart` |
| Synchronous JSON parsing on UI thread | High | `auth_remote_ds.dart` |
| O(n×m) batch validation nested loop | High | `pos_checkout_flow_controller.dart` lines 501–544 |
| No request deduplication — parallel duplicate API calls | High | `sales_invoices_controller.dart` |
| Stream listener memory leak risk | Medium | `frappe_realtime_service.dart` |
| Intermediate list allocations in cache operations | Medium | `pos_local_ds.dart` lines 87–92 |
| POS catalog `_visibleCount` pagination loads all items to memory | Medium | `pos_page.dart` |

### 5.2 Critical — POS Full Widget Rebuild

- **File:** `lib/features/pos/presentation/pages/pos_page.dart`
- **Problem:** 14 state variables (`_searchTerm`, `_visibleCount`, `_isLoadingMore`, `_catalogRefreshPending`, layout mode, etc.) in one `StatefulWidget`; every setState triggers complete rebuild of entire catalog
- **Impact:** Noticeable frame drops on devices with 100+ items; 60 FPS not guaranteed
- **Fix:** Extract `PosCatalogPageController` StateNotifier; use `select()` for granular rebuilds; apply `const` constructors on item cards

### 5.3 Critical — Unbounded Cache Growth

- **Problem:** `_reportCache`, `_metadataCache`, `_runtimeDefaultsCache` are static Maps with no size limit or eviction
- **Impact:** After 30–50 unique report runs, memory usage grows unchecked
- **Fix:** Implement LRU cache with max 50 entries; use `LinkedHashMap` with capacity eviction

### 5.4 High — O(n×m) Batch Validation

- **File:** `pos_checkout_flow_controller.dart` lines 501–544
- **Problem:** Outer loop over cart entries (n) × inner loop over batch options (m) with no early exit; no result caching
- **Impact:** 100 cart items × 10 batches = 1,000 iterations on every revalidation
- **Fix:** Pre-build batch lookup map `Map<itemCode, List<batch>>`; run once before outer loop

### 5.5 High — No Request Deduplication

- **File:** `sales_invoices_controller.dart`
- **Problem:** `loadSalesInvoices()` and `loadMoreSalesInvoices()` can fire multiple concurrent identical requests; no in-flight request guard
- **Impact:** Unnecessary server load; inconsistent state on rapid scroll
- **Fix:** Add `_isFetching` guard; use `Future<T>` caching for in-flight requests

---

## 6. Architecture Assessment

### 6.1 Summary — Score: 7.5/10

**Strengths:**
- Clean Architecture layers strictly followed per feature
- Centralized routing in `app_router.dart`
- Unified print coordinator eliminates parallel print flows
- Riverpod providers properly typed and injected
- Comprehensive logging with domain tracing (AUTH, POS, PRINT, REPORT)
- Realtime binding properly abstracted (`DoctypeLiveRefreshBinding`)

**Weaknesses:**

| Issue | Impact | Priority |
|---|---|---|
| Permissions system not data-driven — hardcoded role strings and 365-line fallback | Cannot add roles without code changes | Critical |
| Cache management scattered across 8+ files with no unified abstraction | Inconsistent TTL/eviction, hard to audit | High |
| Mixed async patterns (async/await vs Future.then vs FutureProvider) | Inconsistent error handling | Medium |
| Presentation layer leaks business logic into pages (pos_page.dart) | Hard to test; tight coupling | Medium |
| `browserPathForLocation()` in navigation policy (Frappe URL mapping) | Wrong responsibility layer | Low |

### 6.2 POS Checkout State Machine

Current states are well-defined:

| Status | Meaning | Transitions |
|---|---|---|
| open | Cart in progress | → returnOpen, createdNotSubmitted |
| returnOpen | Return mode | → createdNotSubmitted |
| createdNotSubmitted | Server draft created | → submitFailed, (cleared on success) |
| submitFailed | Submit failed, retry available | → (cleared on retry) |

**Issue:** State transitions are implicit inside `confirmPayment()` rather than explicit in a state machine class. Recommend `PosCheckoutStateMachine` class.

---

## 7. Test Coverage Assessment

### 7.1 Summary — Score: 5.0/10

| Metric | Value | Target |
|---|---|---|
| Test files | 71 | — |
| Source files | 341 | — |
| Test-to-source ratio | 20.8% | > 30% |
| Features with tests | 14 / 25 (56%) | > 80% |
| Features with ZERO tests | 11 / 25 (44%) | 0% |

### 7.2 Features With No Test Coverage

| Feature | Lines (est.) | Risk Level |
|---|---|---|
| **stock_taking** | ~944 | Critical — core inventory flow |
| **printer_setup** | ~784 | Critical — hardware interaction |
| **expenses** | ~400 | High — financial data |
| **shell** | ~200 | High — navigation routing |
| **suppliers** | ~300 | Medium |
| **territories** | ~250 | Medium |
| **item_groups** | ~200 | Medium |
| **brands** | ~150 | Low |
| **mode_of_payments** | ~150 | Low |
| **warehouses** | ~200 | Low |
| **users** | ~150 | Low |

### 7.3 Test Coverage by Feature

| Feature | Unit | Widget | Integration | Status |
|---|---|---|---|---|
| auth | Yes | Yes | Smoke | Good |
| pos | Yes | Yes | Smoke | Good |
| sales_invoices | Yes | Yes | — | Good |
| items | Yes | Yes | — | Good |
| customers | Yes | — | — | Partial |
| reports | Yes | Yes | — | Good |
| pop | Yes | Yes | — | Good |
| stock_taking | — | — | — | None |
| printer_setup | — | — | — | None |
| expenses | — | — | — | None |
| suppliers | — | — | — | None |
| shell | — | — | — | None |

### 7.4 Test Quality Observations

- Strong unit tests for domain/data layers
- Widget tests cover critical POS, checkout, payment UI
- **Missing:** Integration tests for full POS checkout end-to-end
- **Missing:** Performance tests for large datasets (100+ items)
- **Missing:** Error path tests for offline/network failure scenarios
- **Missing:** Migration tests for database schema changes

---

## 8. CI/CD Pipeline Assessment

### 8.1 Summary — Score: 7.0/10

**Pipeline Steps (`.github/workflows/flutter_ci.yml`):**

| Step | Implemented | Quality |
|---|---|---|
| CHANGELOG enforcement | Yes | Strict — blocks PRs without updates |
| `flutter pub get` | Yes | Standard |
| `dart run build_runner` | Yes | Code generation before analysis |
| `dart analyze` | Yes | Full static analysis |
| `flutter test` | Yes | All unit + widget tests |
| Coverage reporting | **No** | Missing — no codecov/lcov |
| `dart pub audit` | **No** | Missing — security vulnerability scan |
| Integration tests | **No** | Missing — only unit/widget |
| Binary build / APK artifact | **No** | Missing — no release artifact |
| Performance benchmarks | **No** | Missing |

### 8.2 Recommended Pipeline Additions

```yaml
- name: Security audit
  run: dart pub audit

- name: Test with coverage
  run: flutter test --coverage

- name: Upload coverage
  uses: codecov/codecov-action@v4
  with:
    file: coverage/lcov.info

- name: Build APK
  run: flutter build apk --release
  if: github.ref == 'refs/heads/master'
```

---

## 9. Documentation Assessment — Score: 8.5/10

**Excellent:**
- `CLAUDE.md` is comprehensive (91 lines) covering architecture, patterns, commands, troubleshooting
- Cross-cutting patterns documented (routing, printing, reports)
- Feature READMEs exist for POS, Sales Invoices, Reports, Theme

**Missing:**
- No testing strategy documented in CLAUDE.md
- No performance budget guidelines
- No complexity threshold (e.g., "files > 500 lines must be reviewed")
- No security checklist for PRs

---

## 10. Priority Fix Roadmap

### Immediate (Week 1) — Critical Security & Bugs

| Priority | Action | File | Impact |
|---|---|---|---|
| 1 | Upgrade `flutter_secure_storage` to 10.3.1 | `pubspec.yaml` | Security |
| 2 | Add password zeroification after login | `auth_remote_ds.dart` | Security |
| 3 | Add session TTL validation on app resume | `secure_storage_service.dart` | Security |
| 4 | Fix DB migration v6 — add `.nullable()` to addColumn | `local_database.dart:289` | Bug |
| 5 | Upgrade `flutter_riverpod` to 3.3.1 | `pubspec.yaml` | Stability |

### Short-term (Month 1) — Quality & Test Coverage

| Priority | Action | File | Impact |
|---|---|---|---|
| 6 | Add `dart pub audit` to CI pipeline | `flutter_ci.yml` | Security |
| 7 | Write tests for `stock_taking` feature | `test/widget/features/stock_taking/` | Coverage |
| 8 | Write tests for `printer_setup` feature | `test/widget/features/printer_setup/` | Coverage |
| 9 | Extract `PosCatalogPageController` from `pos_page.dart` | `pos_page.dart` | Performance |
| 10 | Add LRU eviction to `_reportCache` (max 50 entries) | `frappe_report_remote_ds.dart` | Performance |
| 11 | Split `confirmPayment()` into 5 smaller methods | `pos_checkout_flow_controller.dart` | Maintainability |
| 12 | Key static caches per username | `frappe_report_remote_ds.dart` | Security |

### Medium-term (Quarter 1) — Architecture

| Priority | Action | Impact |
|---|---|---|
| 13 | Create `PermissionMatrix` class — replace 365-line `_fallbackByRole()` | Maintainability |
| 14 | Build `CacheManager<K,V>` abstraction for all caches | Architecture |
| 15 | Split `frappe_report_remote_ds.dart` into per-report classes | Code quality |
| 16 | Split large form pages (2,000+ lines) into part files or sub-widgets | Code quality |
| 17 | Add `PosCheckoutStateMachine` explicit state transitions | Architecture |
| 18 | Add FK constraints + indexes to Drift schema | Performance |

### Long-term — Hardening

| Priority | Action |
|---|---|
| 19 | Add TLS pinning for Socket.IO realtime connection |
| 20 | Implement per-user cache isolation for all static caches |
| 21 | Add integration tests for full POS checkout flow |
| 22 | Add performance benchmarks (FPS, memory, startup time) |
| 23 | Implement rate limiter interceptor |
| 24 | Move heavy JSON parsing to compute() isolates |

---

## 11. Final Scorecard

| Category | Score | Key Finding |
|---|---|---|
| Code Quality | 6.5/10 | 256-line `confirmPayment()`, 365-line `_fallbackByRole()` |
| Architecture | 7.5/10 | Clean layers; cache and permission systems need abstraction |
| Security | 5.5/10 | No password clearing, no session TTL, outdated secure_storage |
| Performance | 6.0/10 | POS full rebuild, unbounded caches, O(n×m) validation |
| Test Coverage | 5.0/10 | 44% features untested; stock_taking and printer_setup zero coverage |
| Folder Structure | 8.0/10 | Well-organized; minor controller/page separation issues |
| Documentation | 8.5/10 | Excellent CLAUDE.md and READMEs |
| CI/CD | 7.0/10 | Solid base; missing coverage reporting and security audit |
| **Overall** | **6.8/10** | **Production-ready with known gaps — address security issues first** |

---

## 12. Sign-Off

| Role | Name | Signature | Date |
|---|---|---|---|
| Technical Lead | | | |
| Security Reviewer | | | |
| QA Lead | | | |
