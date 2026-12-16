# Units of work

Status key: **Done** (built and checked as stated), **Built, unverified** (code written, not yet
run where the check needs it), **Matt** (needs Matt's hands or a physical iPhone), **Not started**.

"Checked in CI" means the GitHub Actions workflow `.github/workflows/ci.yml` on a macOS runner with
the iOS Simulator. Nothing in this file was approved by Matt unless it says so.

## M0: Prove the risky parts

| Unit | Status | Evidence |
|---|---|---|
| CBL Enterprise 4.1.3 + Vector Search 2.0.0 build via SPM | Done (CI) | `project.yml`, CI job "iOS app build" |
| Indexed query returns the right nearest item | Done (Simulator) | `OnDeviceSearchTests.testVectorIndexReturnsRightNearestItem` |
| MiniLM gives 384 numbers from bundled files | Done (Simulator); airplane mode on iPhone: **Matt** | `testEmbeddingHas384Dimensions` |
| "chain keeps falling off" closer to chain than brake phrase | Done: 0.71 vs -0.05 cosine | `testChainPhrasesAreCloserThanBrakePhrases` |
| Same build in the Simulator | Done (CI) | CI runs the app's tests in the Simulator |
| Same on a physical iPhone in airplane mode after a fresh install | **Matt** | Needs a device; see `operations.md` |
| Report app size, model load time, search time | Simulator: Debug app 141 MB (model ~90 MB), load 0.7 s, search median 147 ms. iPhone: **Matt** | Annotations `app-size`, `M0|model load s`, `SEARCH|search ms` |

## M1: Offline repair search

| Unit | Status | Evidence |
|---|---|---|
| S1 to S4: search, ranked top 3, rideability label, "No good match" | Built, unverified on device | `RiderHomeView`, `rankGuides` + unit tests |
| S5 Do not ride: warning and Request SAG above steps | Built | `GuideView` |
| S6 large numbered steps | Built | `GuideView` (title2 semibold, Dynamic Type) |
| S7 Request SAG on every rider screen | Built | `safeAreaInset` on home and guide |
| A2 works with no login and no network | Built; Simulator test runs offline paths | No network calls outside `SyncService` |
| A3 disclaimer, A4 911 banner | Built, unit tested | `EmergencyFooter`, `InjuryCheck` tests |
| 40 guides from Appendix A | Written. **Matt must review as a cyclist before they count as done.** | `tools/guides/guides_source.py` |
| Section 12 search test prints its table | Done: `docs/search-results.md` (23/25, 5/5) | `testSearchQualityAppendixB`, `docs/search-results.md` |
| Under 300 ms on the test iPhone | **Matt** (Simulator numbers in CI only) | |

## M2: SAG request, local only

| Unit | Status | Evidence |
|---|---|---|
| R1 two taps, note + guide attached and editable | Built | `RequestSagButton`, `RequestSagSheet` |
| R2 saves locally at once | Built | `AppModel.requestSag` |
| R3 location with accuracy and time, saved without a fix | Built | `GeoFix`, `updateLocation` fills it later |
| R4 one status from section 5 | Done (unit tests) | `RequestStatusTests`: one test per row |
| R5 fallback options until confirmed | Built | `RiderStatus.showsFallbackOptions` |
| R6 rolling again, offline wording | Built + tested | rows 6 and 7 |
| R7 one open request | Built | `AppModel.requestSag` guard, `isRequestOpen` |
| R8 (P1) 50 m / 2 min updates, background | Built, **VERIFY on device** | `LocationService` |
| D1 to D4 dispatch list | Built + ordering tested | `DispatchBoardTests` |
| D5 (P1) Apple Maps | Built | `DispatchRowView` |
| Debug switch between roles | Built | Settings > Role |
| Force quit never loses a request | Built (saved before UI updates); **Matt** to test | |

## M3: Sync

| Unit | Status | Evidence |
|---|---|---|
| Replicator: guides pull only, requests/dispatches push+pull, phrases never | Built | `SyncService` |
| "Pushed" from replicator, persisted | Built | `isDocumentPending` + `local_meta` |
| Capella account | In progress | `operations.md` |
| App Services endpoint, functions, users | Not started | |
| `rider2` cannot read or change `rider1`'s request, tested against the endpoint | Script written | `scripts/test-access-rules.sh` |
| iPhone + Simulator see each other's changes; offline then reconnect; cancel vs. en route | **Matt** | Needs iPhone |

## M4: Demo ready

| Unit | Status | Evidence |
|---|---|---|
| A1 Ready for offline | Built | `ReadyView` |
| Reset demo under 10 s | Built (local purge) | Settings > Debug |
| README | Written | `README.md` |
| Section 13 script three times in a row | **Matt** | |
