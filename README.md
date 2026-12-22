# SAG Wagon

A native iOS demo for **Couchbase Mobile**: a cyclist breaks down on a long supported ride, often
with no signal, and the app helps two ways at once.

1. **Fix it yourself.** Describe the problem in plain words. On-device vector search over 40 repair
   guides finds the right one, fully offline.
2. **Call for backup.** Send your location to the event's SAG (support and gear) team. The status
   only ever says what the app can prove ("Saved on your phone. Not sent yet." until the replicator
   confirms the push). Cancel with "I'm rolling again".

The event, **Cheddar Crossing 100**, is made up; the bundled route is a real 136.5-mile Wisconsin
ride. This app does not contact emergency services.

Full spec: [`REQUIREMENTS.md`](REQUIREMENTS.md). Build record: [`docs/ai-dlc/`](docs/ai-dlc/).

## Architecture

```mermaid
flowchart LR
  subgraph iPhone["Rider iPhone (offline-first)"]
    UI[SwiftUI rider screens] --> Model[AppModel]
    Model --> Core["SagCore<br/>status, ranking, mile marker<br/>(pure Swift, unit tested)"]
    Model --> Emb["MiniLM embedder<br/>all-MiniLM-L6-v2, 384 dims<br/>bundled, swift-embeddings"]
    Model --> CBL[("Couchbase Lite EE 4.1<br/>scope sag")]
    CBL --- G[guides]
    CBL --- P["guide_phrases<br/>vector index + FTS<br/>(local only)"]
    CBL --- R[requests]
    CBL --- D[dispatches]
  end
  subgraph Cloud["Capella free tier"]
    AS["App Services endpoint<br/>access functions per collection"] --- B[("bucket sag-wagon<br/>scope sag")]
  end
  subgraph Sim["SAG dispatch (Simulator)"]
    DUI[Dispatch list] --> DCBL[(Couchbase Lite)]
  end
  G <-. pull only .-> AS
  R <-. push + pull .-> AS
  D <-. push + pull .-> AS
  DCBL <-. push + pull .-> AS
```

- **Search:** each guide has ~5 rider-language phrases. Each phone embeds them on first launch
  (vectors are derived data and never sync). A query is embedded, the 15 nearest phrases come from
  `APPROX_VECTOR_DISTANCE` on a 4-centroid cosine index, phrases are grouped by guide, and anything
  past the distance cutoff is dropped, so a weak match shows "No good match" instead.
- **Requests:** the rider writes `requests`, the SAG team writes `dispatches`. Separate documents
  mean offline edits never overwrite each other. One pure function turns both into one rider status
  (`Packages/SagCore/Sources/SagCore/RequestStatus.swift`), with a unit test per row.
- **Location:** both phones bundle the same GPX route. The rider's request carries a mile marker
  (`"mile": 62.4`), and dispatch looks that mile up in its own copy to put a pin in Apple Maps. The
  raw GPS fix is also sent; dispatch uses it for the pin when the rider is off route (no mile
  marker), and to show how old the location is.
- **Access control:** App Services functions in `appservices/` put each request in its rider's
  channel and the `sag` channel. Riders never receive another rider's location.

Honest note: with ~200 phrase vectors a brute-force scan would be just as fast. The vector index is
here to exercise the product the way a larger guide library would.

## Setup

Requirements: Xcode 16+ (iOS 18 SDK), [XcodeGen](https://github.com/yonaskolb/XcodeGen), an iPhone on
iOS 18+ for the rider side.

```sh
./scripts/fetch-model.sh                 # downloads MiniLM (~90 MB) into the app bundle folder
brew install xcodegen && xcodegen        # generates SagWagon.xcodeproj
open SagWagon.xcodeproj                  # set your signing team, run on iPhone and Simulator
```

Search and guides work on first launch with no login and no network. For sync, follow
[`docs/capella-setup.md`](docs/capella-setup.md), then copy
`SagWagon/Resources/AppConfig.example.plist` to `AppConfig.plist` (git-ignored) and paste the
endpoint URL. Passwords are typed in the app and stored in the Keychain.

**Licensing:** Couchbase Lite Enterprise and its Vector Search extension have their own license
terms. They are pulled through SPM; no binaries are in this repo. Review the terms before
distributing a build. MiniLM is Apache-2.0.

### Demo location and route

Demo location is on by default at mile 62.4, so the demo works indoors. Change the mile, or turn it
off to use real GPS, in Settings. The choice is remembered between launches.

To use another route, add its GPX to `SagWagon/Resources/`, then change the file name in
`project.yml` (XcodeGen does not bundle `.gpx` files by itself), `AppModel.swift` and the route
tests, and run `xcodegen` again. Rider and dispatch need builds with the same route. Rest stops are
optional: waypoints named like "Stop 3: Old Creamery" give positions such as "between stops 3 and 4".

### Tests

```sh
cd Packages/SagCore && swift test        # status table, dispatch list, mile marker, ranking, 911 words
xcodebuild test -project SagWagon.xcodeproj -scheme SagWagon \
  -destination 'platform=iOS Simulator,name=iPhone 16'   # M0 checks + search quality on CBL
python3 tools/search_eval/eval.py        # quick semantic check / cutoff calibration (needs sentence-transformers)
./scripts/test-access-rules.sh           # access rules against the live endpoint (needs appservices/.env)
```

GitHub Actions runs the first three on every push (`.github/workflows/ci.yml`).

## Search results

See [`docs/search-results.md`](docs/search-results.md) for the Appendix B table, semantic vs.
keyword, with every miss.

## Known limits

- Location is GPS only; no offline map tiles or directions.
- The 911 banner is a simple word list. It errs toward showing.
- "Reset demo" clears this phone only; `scripts/purge-event-data.sh` clears the server.
- Free tier Capella pauses after 72 hours idle; see the warning in `docs/capella-setup.md`.
- Background location + replication (R8) needs testing on a device.

## What comes next

- Bluetooth relay between riders (design answers in
  [`docs/bluetooth-relay.md`](docs/bluetooth-relay.md); the access rules make it a real design problem).
- More guides and photos, and guide updates pushed from App Services during an event.
