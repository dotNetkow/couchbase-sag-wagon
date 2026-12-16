# Decisions

"Approved by" says who approved each decision. **Not approved** means Claude decided it during the
autonomous run Matt asked for on 2026-12-15 (see `inception.md`) and Matt has not reviewed it yet.

## D-001 Pin package versions

- Couchbase Lite Swift EE **4.1.3** (latest 4.1.x tag on 2026-12-15), Vector Search **2.0.0**,
  swift-embeddings **0.1.1**. Exact versions in `project.yml` so a demo build can't drift.
- Approved by: stack from REQUIREMENTS section 3 (Matt); exact pins **Not approved**.

## D-002 Embedding runtime: swift-embeddings first

- Options: swift-embeddings (MLTensor, loads safetensors from a local folder); Core ML conversion
  plus a WordPiece tokenizer (fallback); `NLEmbedding` (ruled out by section 3).
- Chosen: swift-embeddings `Bert.loadModelBundle(from: URL)`, mean pooling, normalized, max 256
  tokens, behind the `Embedder` protocol.
- Source reading: the `from: URL` overload builds the tokenizer with
  `AutoTokenizer.from(modelFolder:)` and reads `config.json` and `model.safetensors` from disk; it
  does not call the Hub. The Hub download path is only in the `from: hubRepoId` overload.
- **VERIFY (no network on a fresh install):** iOS Simulator in CI, fresh simulator, model loaded
  from the app bundle in 0.7 to 1.0 s and returned 384 numbers. The CI runner has network, so this
  shows no download is attempted by the code path, not that airplane mode works. Physical iPhone in
  airplane mode: **pending, Matt**.
- Embedding all 256 phrases: 40.9 s one at a time, 1.5 s in batches of 32 (attention-masked mean
  pooling). The app uses batches.
- Approved by: **Not approved** (follows section 3's stated first choice).

## D-003 Model files are fetched at build time, not committed

- `scripts/fetch-model.sh` downloads the 9 MiniLM files (~90 MB) into the git-ignored
  `SagWagon/Resources/MiniLM`, bundled as a folder resource. Keeps the repo small; the app still has
  the model offline from first launch.
- Approved by: **Not approved**.

## D-004 Project generated with XcodeGen

- `project.yml` instead of a committed `.xcodeproj`: reviewable diffs, and CI can build it.
- Approved by: **Not approved**.

## D-005 Product logic in a separate Swift package (`Packages/SagCore`)

- Status function, dispatch ordering, ranking, cutoff, mile marker, 911 list. No SwiftUI or
  Couchbase types (section 15). Tested with `swift test` on macOS.
- Approved by: follows section 15 (Matt).

## D-006 Vector index settings

- 384 dims, cosine, `encoding = .none` (the Swift API is an enum case, not `.none()`), 4 centroids, `numProbes = 4`; query
  `APPROX_VECTOR_DISTANCE(embedding, $vector, "COSINE", 4)`, `LIMIT 15`, group by guide, top 3.
- Approved by: section 7 (Matt).
- **VERIFY index used:** confirmed in the Simulator. `query.explain()` shows
  `SCAN kv_.sag.guide_phrases:vector:phrase_vectors VIRTUAL TABLE` with
  `vectorsearch_probes(vector, 4)` and `LIMIT 15`. Nearest item for "chain keeps falling off" is
  `chain-drop-inner`. Vector query 1.9 to 3.0 ms.
- **VERIFY trained:** no public API reports training state, and the plan doesn't say. With 256
  vectors and 4 centroids the collection passes the 25-per-centroid minimum; untrained indexes fall
  back to a scan, which would give the same results at this size. Logged in `dx-notes.md`.

## D-007 Status precedence when a rider edit is not pushed yet

- Section 5 lists rows but not what happens when a dispatch exists and the rider's newest revision
  (for example a location update) is not pushed. Chosen: a dispatch state wins over "not pushed",
  because the dispatch proves the SAG team already has the request. "Rolling again" still wins over
  everything.
- Approved by: **Not approved**. Test: `testUnpushedEditKeepsDispatchStatus`.

## D-008 Acknowledging "Stand down driver"

- D4 asks for one tap to acknowledge. The dispatch states are only `received`, `en_route`,
  `arrived`, `closed`, so acknowledging writes `closed`, which also drops the row off the list.
- Approved by: **Not approved**.

## D-009 Keyword baseline query

- First version: the rider's non-stop words joined with `OR` in one `MATCH`. Couchbase Lite
  rejected it in the Simulator: `malformed MATCH expression: [chain OR falling OR shift OR down]`.
- Now: one `MATCH` per word, merged so phrases matching more words rank first, then by `RANK()`.
  An AND query would almost never match natural sentences and would make the baseline look worse
  than a fair keyword search.
- Approved by: **Not approved**.

## D-010 Role name format in `requireRole`

- Section 8: the docs show `requireRole("role:editor")`. In Sync Gateway, `requireRole` takes the
  bare role name; the `role:` prefix is used when granting channel access to a role
  (`access("role:x", ...)`). The functions use `requireRole("sag")`.
- **Verified 2026-12-16 in the Capella Test Function panel:** a mock user with role `sag` passed on guides and dispatches; a user without it got `403 sg missing role`.
- Approved by: **Not approved**.

## D-011 `channel()` with an array

- The section 8 starting function calls `channel("rider-" + doc.riderId, "sag")` with two
  arguments. The documented signature takes one argument, a string or an array. Changed to
  `channel(["rider-" + doc.riderId, "sag"])`.
- **Verified 2026-12-16 in the Capella Test Function panel:** a requests write by rider1 was assigned channels `rider-rider1` and `sag`; the same doc written by rider2 got `403 sg wrong user`.
- Approved by: **Not approved**.

## D-012 Demo location defaults to on

- Default mile 62.4 so the demo works indoors on first launch; a "DEMO LOCATION" badge shows on every
  rider screen while it is on (section 9). Turn off in Settings for real GPS.
- Approved by: **Not approved**.

## D-013 Pushed-state tracking

- `isPushed` = the request's current revision ID equals the revision recorded in the local-only
  `sag.local_meta` collection after a push event, or `Replicator.isDocumentPending` says false for a
  running replicator. Never network reachability. Persisted, so it survives restarts.
- Approved by: section 5 rule (Matt); mechanism **Not approved**.

## D-014 Guides: pull only, remote wins

- `pushFilter` returns false for `guides`; a custom conflict resolver returns the remote document.
  Bundled guides are only written when the local copy is missing or has a lower `contentVersion`.
- Approved by: sections 6 and 8 (Matt).

## D-015 Background replication (R8)

- `allowReplicatingInBackground = true`, plus `CLBackgroundActivitySession` and
  `allowsBackgroundLocationUpdates` while a request is open. **VERIFY on device:** pending, Matt.
- Approved by: **Not approved**.

## D-016 Distance cutoff

- Chosen from the calibration queries in `tools/search_eval/queries.json` (not Appendix B):
  see `docs/search-results.md`.
- Approved by: **Not approved**.

## D-017 Capella sign-up with GitHub

- Approved by: **Matt**, 2026-12-15 (decision card).
