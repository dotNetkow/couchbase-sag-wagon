# SAG Wagon: Requirements

Native iOS demo app for Couchbase Mobile. Owner and approver: Matt Netkow. Version 1.0, 2026-12-15.

## 0. Instructions for Claude Code

1. Read this whole file before writing code.
2. Work one milestone at a time (section 10). Stop at the end of each milestone, show the acceptance checks passing, and wait for Matt's approval.
3. Start with M0. It tests the risky assumptions. If one fails, report it with options instead of working around it silently.
4. Items marked **VERIFY** come from documentation and have not been run. Check them against the installed SDK and record the result in `docs/ai-dlc/decisions.md`.
5. If a requirement is unclear or wrong, ask. Do not invent product behavior.
6. Never commit passwords or endpoint credentials.

## 1. Intent

A cyclist breaks down on a long supported ride, often with no cell signal. SAG Wagon helps in two ways at once:

1. **Fix it yourself.** Describe the problem in plain words and get the right repair guide, fully offline.
2. **Call for backup.** Send your location to the event's SAG (support and gear) team so a driver can find you. Keep trying the repair while you wait, and cancel if you get rolling.

The demo must show, in about three minutes, on-device vector search, offline-first storage, and cloud sync each doing a job the rider needs.

### Users

| User | Needs |
|---|---|
| Rider | A usable fix quickly, with tired hands and no signal. Certainty about whether help is really coming. |
| SAG dispatcher | Who needs help, where, how fresh the location is, and who no longer needs a pickup. |

### Product principles

- **Never imply help is coming when it is not.** Every status must reflect what the app can prove.
- **Offline is the normal state,** not an error state.
- **No guide is better than a wrong guide.**

## 2. Scope

| In v1 | Out of v1 |
|---|---|
| Rider search, guides, and SAG request | Offline map tiles |
| SAG dispatch screen (same app, different login) | Turn-by-turn directions |
| GPS location with mile marker | Medical guidance |
| Sync through Capella App Services | Push notifications |
| Search quality test | Account sign-up, Android, web |
| | Edge Server (riders break down between rest stops, not at them) |

Bluetooth relay between riders is a stretch goal (section 11).

## 3. Technical stack

| Area | Choice |
|---|---|
| App | Swift, SwiftUI, iPhone only, minimum iOS 18 |
| Database | Couchbase Lite Swift **Enterprise**, latest 4.1.x. SPM: `https://github.com/couchbase/couchbase-lite-swift-ee.git` |
| Vector search | Couchbase Lite Vector Search extension, from 2.0.0. SPM: `https://github.com/couchbase/couchbase-lite-vector-search-spm.git` |
| Embeddings | `all-MiniLM-L6-v2`, 384 dimensions, run on device from files bundled in the app |
| Sync | Capella App Services, free tier |
| Location | Core Location |

Notes:

- Call `try Extension.enableVectorSearch()` before opening the database.
- **Do not use Apple's `NLEmbedding.sentenceEmbedding`.** Developers report that it returns `nil` on physical iOS 27 devices.
- For running MiniLM, first try the `swift-embeddings` package (`https://github.com/jkrukowski/swift-embeddings`) loading from a local folder. Fall back to a Core ML conversion with a WordPiece tokenizer. **VERIFY** that either works with no network on a fresh install.
- Put the model behind an `Embedder` protocol so it can be swapped.
- Couchbase Lite Enterprise has its own license terms. Pull it through SPM, do not copy binaries into the repo, and have Matt review the terms before distributing a build.

## 4. Functional requirements

Priority: **P0** is required for the demo. **P1** is wanted. Cut P1 first.

### Search and guides

| ID | Pri | Requirement |
|---|---|---|
| S1 | P0 | Rider types a problem in plain language and gets up to 3 ranked guides with networking off. |
| S2 | P0 | Results come from a Couchbase Lite vector index queried with `APPROX_VECTOR_DISTANCE`, not from app-side math. |
| S3 | P0 | Each result shows title, estimated minutes, tools needed, and a rideability label: **Ride on**, **Ride easy to the next stop**, or **Do not ride**. |
| S4 | P0 | If no result passes the distance cutoff, show "No good match" and offer a SAG request. Never show a weak match as an answer. |
| S5 | P0 | A **Do not ride** guide opens with that warning and a Request SAG button above any steps. |
| S6 | P0 | A guide shows numbered steps in large text that can be read at arm's length in sunlight. |
| S7 | P0 | Request SAG is reachable from every rider screen, including an open guide. |
| S8 | P1 | Rider can filter by parts they are carrying. Implement as a hybrid query: a `WHERE` filter plus vector distance. |
| S9 | P1 | A debug screen shows semantic and keyword (full-text) results side by side for the same query. |

### SAG request

| ID | Pri | Requirement |
|---|---|---|
| R1 | P0 | Request SAG takes two taps: open, confirm. A note and the current guide attach automatically and stay editable. |
| R2 | P0 | The request saves locally at once, online or offline. |
| R3 | P0 | The request includes latitude, longitude, accuracy in meters, and time of fix. If there is no fix, save the request anyway, say so, and keep trying. |
| R4 | P0 | The rider sees exactly one status from section 5. |
| R5 | P0 | Until a person on the SAG team confirms, show other options: flag down a rider, or call the SAG phone number (configurable). |
| R6 | P0 | "I'm rolling again" cancels the request. If offline, say the SAG team does not know yet. |
| R7 | P0 | A rider can have only one open request. |
| R8 | P1 | While a request is open, update location after 50 m of movement or every 2 minutes, including with the screen locked. Stop when the request closes. |

### SAG dispatch

| ID | Pri | Requirement |
|---|---|---|
| D1 | P0 | List open requests, updating live: rider name, bib, problem, mile marker, and wait time. |
| D2 | P0 | Show location age and accuracy, for example "4 min ago, within 12 m". Highlight fixes older than 10 minutes. |
| D3 | P0 | Actions in order: Confirm received, Driver on the way (with ETA), Arrived, Close. |
| D4 | P0 | If a rider is rolling again, move the request to the top as "Stand down driver" with one tap to acknowledge. |
| D5 | P1 | Open the rider's location in Apple Maps. The pin comes from the request's mile marker and the bundled GPX. |

### Setup and safety

| ID | Pri | Requirement |
|---|---|---|
| A1 | P0 | A "Ready for offline" screen checks: guides present, every phrase embedded, model loaded, a test search passes, location allowed, last sync time. |
| A2 | P0 | Search and guides work on first launch with no login and no network. |
| A3 | P0 | Rider screens state: "This app does not contact emergency services. If someone is hurt, call 911." |
| A4 | P0 | If the search text suggests an injury or illness (crash, bleeding, hit head, dizzy, chest pain, and similar), show a "Call 911" banner above all results. Use a simple local word list. |

## 5. Request status

The rider and the SAG team write to **separate documents**, so offline edits by one side never overwrite the other. The app derives the status from both.

| What is true | Rider sees |
|---|---|
| Request saved, not yet pushed | **Saved on your phone. Not sent yet.** |
| Pushed to App Services, no dispatch document | **Sent. Waiting for the SAG team to confirm.** |
| Dispatch state is `received` | **SAG has your request.** |
| Dispatch state is `en_route` | **Driver on the way.** ETA and time of last update |
| Dispatch state is `arrived` | **Driver has arrived.** |
| Rider is rolling again, not yet pushed | **Cancel saved. The SAG team does not know yet.** |
| Rider is rolling again, pushed | **Canceled. Have a good ride.** |
| Dispatch state is `closed` | **Request closed.** |

Rules:

- "Rolling again" overrides every dispatch state on the rider's screen.
- Determine "pushed" from the replicator (pending document check or document replication events), never from whether the phone appears to be online. Persist the result so it survives a restart.
- Put this logic in one pure function with a unit test for every row.

## 6. Data model

Scope: `sag`.

### `guides` (synced, pull only for all devices)

```json
{
  "_id": "guide::chain-drop-inner",
  "title": "Chain falls off toward the frame",
  "summary": "The chain drops past the smallest chainring.",
  "phrases": ["chain drops off the small ring", "chain falls to the inside"],
  "steps": ["..."],
  "tools": ["small screwdriver"],
  "requiredParts": [],
  "minutes": 5,
  "rideability": "ride_on",
  "contentVersion": 1
}
```

`rideability` is `ride_on`, `ride_easy`, or `do_not_ride`.

Guides ship in the app as JSON and load on first launch. App Services can then update them. On conflict, the remote version wins.

### `guide_phrases` (local only, never synced)

```json
{
  "_id": "phrase::chain-drop-inner::0",
  "guideId": "guide::chain-drop-inner",
  "text": "chain drops off the small ring",
  "requiredParts": [],
  "embedding": [0.01, -0.02],
  "modelId": "all-MiniLM-L6-v2"
}
```

Vectors are derived data. Each phone computes its own from the guide text and recomputes when the guide or `modelId` changes. The `embedding` above is shortened; real ones have 384 numbers.

### `requests` (synced, written only by the rider)

```json
{
  "_id": "request::<uuid>",
  "riderId": "rider1",
  "riderName": "Alex",
  "bib": "214",
  "intent": "needs_help",
  "note": "chain keeps falling off",
  "guideId": "guide::chain-drop-inner",
  "location": {"lat": 43.07, "lon": -89.40, "accuracyM": 12, "capturedAt": "2026-12-15T16:00:00Z"},
  "mile": 62.4,
  "createdAt": "2026-12-15T16:00:00Z",
  "updatedAt": "2026-12-15T16:00:00Z"
}
```

`intent` is `needs_help` or `rolling_again`. `riderId` equals the App Services user name and cannot change.

### `dispatches` (synced, written only by the SAG team)

```json
{
  "_id": "dispatch::<request uuid>",
  "requestId": "request::<uuid>",
  "riderId": "rider1",
  "state": "received",
  "driverName": null,
  "etaMinutes": null,
  "updatedAt": "2026-12-15T16:02:00Z"
}
```

`state` is `received`, `en_route`, `arrived`, or `closed`.

## 7. Vector search

- Create the index on `guide_phrases.embedding`: 384 dimensions, cosine metric, no encoding.
- Expect about 200 phrases (40 guides, 5 phrases each). Start with 4 centroids so the collection passes the minimum training size of 25 vectors per centroid, and probe all 4.
- The metric in the query must match the index.
- Fetch about 15 nearest phrases, group them by guide using the best distance, and return the top 3 guides.
- A vector query that is not hybrid needs a `LIMIT`. `OR` cannot be combined with `APPROX_VECTOR_DISTANCE` in a `WHERE` clause.
- Confirm from the query plan or logs that the vector index is used and trained.
- Be honest in the README: at 200 vectors a full scan would also be fast. The index is here to exercise the product.

Also create a full-text index on phrase text for the keyword baseline.

## 8. Sync and access control

- Use continuous replication. `guides` is pull only. `requests` and `dispatches` push and pull.
- `guide_phrases` is never added to the replicator.
- The app must be fully usable when the endpoint is unreachable, turned off, or not configured.
- For R8, **VERIFY** background replication settings while background location is active.

### Test users

| User | Role | Channels |
|---|---|---|
| `rider1` | none | `rider-rider1` on `requests` and `dispatches` |
| `rider2` | none | `rider-rider2` on `requests` and `dispatches` |
| `sag1` | `sag` | `sag` on `requests` and `dispatches` |

### Rules to enforce on the server

| Collection | Write | Read |
|---|---|---|
| `guides` | `sag` role | Everyone (public channel `!`) |
| `requests` | Only the rider named in `riderId`. The `sag` role may delete. | That rider and the `sag` channel |
| `dispatches` | `sag` role | That rider and the `sag` channel |

Starting point for `requests`:

```javascript
function (doc, oldDoc, meta) {
  if (doc._deleted) {
    requireRole("sag");
    return;
  }
  if (!doc.riderId) {
    throw({forbidden: "riderId is required"});
  }
  if (oldDoc && !oldDoc._deleted && oldDoc.riderId !== doc.riderId) {
    throw({forbidden: "riderId cannot change"});
  }
  requireUser(doc.riderId);
  channel("rider-" + doc.riderId, "sag");
}
```

**VERIFY** the role name format. The App Services page shows `requireRole("role:editor")`, with a prefix. Use the Test Function panel in Capella. Store all three functions in `appservices/`.

### Capella setup (Matt does this by hand)

Write `docs/capella-setup.md` with exact steps: create the bucket, scope, and three synced collections; create the App Endpoint and link them; paste the functions; create the role and users; copy the public `wss` URL; resume the endpoint if it shows Offline.

Warn clearly in that file: **the free tier turns off the cluster and App Services after 72 hours of inactivity.** Turn it on and test the day before the interview.

### Configuration and privacy

- Keep the endpoint URL in a git-ignored config file with a checked-in example. Enter passwords in the app and store them in the Keychain.
- Riders never receive another rider's location.
- Provide a script or documented step that deletes all requests and dispatches after the event.

## 9. Location and route

- Ask for location permission with a clear reason. P0 needs "While Using" only.
- Bundle a route as GPX. Find the nearest point on it and show "Mile 62.4, between stops 3 and 4". If the rider is more than half a mile away, show "Off route" with coordinates.
- Use a fictional event, **Cheddar Crossing 100** (placeholder name), with the route Matt supplied (`RAW_135_Paved_Sunday_2024.gpx`). It has no rest stops marked, so positions read "Mile 62.4, on route". Do not use a real event's name or logo.
- Add a debug "Demo location" setting that places the rider on the route, since the demo will run indoors. Label it clearly whenever it is on.

## 10. Milestones

If time runs short, M3 is the minimum demo.

### M0: Prove the risky parts

On a physical iPhone, with a bare screen:

- [ ] Couchbase Lite Enterprise and the vector extension build, and an indexed query returns the right nearest item.
- [ ] MiniLM produces a 384-number vector in airplane mode after a fresh install.
- [ ] "chain keeps falling off" is closer to "chain drops off the small ring" than to "brake pads are worn".
- [ ] The same build runs in the iOS Simulator, which will act as the dispatch screen.

Report app size, model load time, and search time. **Stop for approval.**

### M1: Offline repair search

- [ ] S1 to S7, A2, A3, and A4 work in airplane mode. The Request SAG button can be a placeholder.
- [ ] All 40 guides in Appendix A exist. **Matt reviews them as a cyclist before they count as done.**
- [ ] The search test in section 12 runs and prints its results table.
- [ ] Search feels instant: target under 300 ms after the model loads, on the test iPhone.

**Stop for approval.**

### M2: SAG request, local only

- [ ] R1 to R7 and D1 to D4 work on one device against the local database, with a debug switch between roles.
- [ ] Every row in section 5 has a passing unit test.
- [ ] Force-quitting the app never loses a request.

**Stop for approval.**

### M3: Sync

- [ ] Rider on iPhone and dispatcher in the Simulator see each other's changes.
- [ ] A request made offline shows "Not sent yet", then sends by itself on reconnect.
- [ ] A rider cancels offline while the dispatcher sets "Driver on the way". After reconnect both changes survive and dispatch shows "Stand down driver".
- [ ] `rider2` cannot read or change `rider1`'s request. Prove this with a test against the endpoint.

**Stop for approval.**

### M4: Demo ready

- [ ] A1 works, plus any P1 items Matt picks.
- [ ] A debug "Reset demo" action restores a known starting state in under 10 seconds.
- [ ] README covers the problem, an architecture diagram, setup, search results, known limits, and what comes next.
- [ ] The script in section 13 runs three times in a row without a failure.

## 11. Stretch: Bluetooth relay

Goal: a stranded rider's request hops to a passing rider's phone and reaches App Services when that phone finds signal. Couchbase Lite 4.1 supports Bluetooth in its Multipeer Replicator.

Do not start this without approval. Answer these questions in writing first:

1. Can a document received from a peer be pushed on to App Services by that phone? The docs do not say.
2. The access rule in section 8 would **reject** that push, because the relaying phone is signed in as a different rider. What is the safe alternative?
3. The relay puts a rider's location on a stranger's phone. How is it protected and deleted?
4. How does the stranded rider learn that the request arrived?

This needs two physical iPhones. Even if it is never built, the written answers are useful.

## 12. Search quality test

- Run every query in Appendix B through both semantic and keyword search.
- Report for each: correct guide in first place, correct guide in the top 3, and off-topic queries correctly rejected.
- Goal for semantic search: correct guide in the top 3 for at least 22 of 25, and at least 4 of 5 off-topic queries rejected.
- **Do not copy Appendix B wording into guide phrases,** and do not edit the queries to raise the score. Report the real numbers, including misses.
- Choose the distance cutoff from a separate set of about 10 queries you write yourself. List them in the results.
- Save the results to `docs/search-results.md`.

## 13. Demo script

Setup: rider app on the iPhone, dispatch in the Simulator on the Mac, Demo location on at mile 62.4. In airplane mode, confirm Wi-Fi is also off.

1. Show "Ready for offline", then turn on airplane mode.
2. Search "chain keeps falling off when I shift down". Open the guide.
3. Show the same search with keywords only, if S9 is built.
4. Request SAG. Point out "Saved on your phone. Not sent yet."
5. Turn airplane mode off. The request appears on dispatch by itself.
6. Dispatcher confirms and sends a driver. The rider's status updates.
7. Rider taps "I'm rolling again". Dispatch shows "Stand down driver".
8. Close with the Bluetooth relay as the next step, and why the access rules make it a real design problem.

## 14. AI-DLC record

Run the project using the three AI-DLC phases and keep the evidence in `docs/ai-dlc/`:

| File | Contents |
|---|---|
| `inception.md` | Intent, your clarifying questions, Matt's answers |
| `units.md` | Milestones broken into units of work, with status |
| `decisions.md` | Each technical decision, options considered, VERIFY results, who approved it |
| `operations.md` | Setup, pre-demo checklist, known issues |

Record only what happened. Do not backfill questions or approvals that did not occur. Also keep `docs/dx-notes.md`: a short log of anything in the Couchbase docs or SDK that was confusing, wrong, or missing, with links.

## 15. Engineering standards

- Keep product logic (status, search ranking, mile marker) separate from SwiftUI and Couchbase types so it can be unit tested.
- Run embedding and database work off the main thread.
- Show errors a rider can act on. Log details for developers, without location or credentials.
- Support Dynamic Type and VoiceOver on P0 screens. Never signal status by color alone.
- Make small commits that name the requirement ID.

## Appendix A: Guide topics

Write original text. Do not copy from published repair manuals. Keep each guide to 8 steps or fewer, using only tools a rider might carry. A `do_not_ride` guide says how to make the bike safe to move and tells the rider to request SAG.

| # | Slug | Rideability |
|---|---|---|
| 1 | flat-tube-replace | ride_on |
| 2 | flat-tubeless-plug | ride_on |
| 3 | tire-sidewall-cut | ride_easy |
| 4 | valve-wont-inflate | ride_on |
| 5 | repeat-flat-find-cause | ride_on |
| 6 | pinch-flat | ride_on |
| 7 | co2-inflator-use | ride_on |
| 8 | broken-spoke | ride_easy |
| 9 | wheel-out-of-true | ride_easy |
| 10 | loose-wheel-axle | do_not_ride |
| 11 | tire-bead-not-seated | ride_on |
| 12 | chain-drop-inner | ride_on |
| 13 | chain-drop-outer | ride_on |
| 14 | broken-chain | ride_easy |
| 15 | chain-skipping | ride_easy |
| 16 | rear-shifting-misaligned | ride_on |
| 17 | bent-derailleur-hanger | ride_easy |
| 18 | derailleur-in-spokes | do_not_ride |
| 19 | front-derailleur-rub | ride_on |
| 20 | broken-shift-cable | ride_easy |
| 21 | electronic-shifting-dead | ride_easy |
| 22 | dry-squeaky-chain | ride_on |
| 23 | jammed-chain | ride_on |
| 24 | loose-crank-arm | do_not_ride |
| 25 | clicking-bottom-bracket | ride_easy |
| 26 | rim-brake-rub | ride_on |
| 27 | disc-brake-rub | ride_on |
| 28 | brake-lever-no-resistance | do_not_ride |
| 29 | brake-cable-snapped | do_not_ride |
| 30 | disc-pads-worn | do_not_ride |
| 31 | squealing-brakes | ride_on |
| 32 | loose-headset | do_not_ride |
| 33 | handlebar-slipping | do_not_ride |
| 34 | seatpost-slipping | ride_on |
| 35 | saddle-loose-or-tilted | ride_on |
| 36 | loose-cleat | ride_easy |
| 37 | cleat-stuck-in-pedal | ride_easy |
| 38 | loose-pedal | do_not_ride |
| 39 | cracked-frame-or-fork | do_not_ride |
| 40 | rattling-accessory | ride_on |

A `do_not_ride` label may change to rideable only where the guide includes a complete fix and a check that proves it worked. Matt decides these case by case.

## Appendix B: Search test queries

| # | Query | Accept |
|---|---|---|
| 1 | chain keeps falling off when I shift down | chain-drop-inner |
| 2 | chain came off on the outside by my foot | chain-drop-outer |
| 3 | snapped my chain on that last climb | broken-chain |
| 4 | pedals jump forward when I push hard | chain-skipping |
| 5 | gears in back won't stay put | rear-shifting-misaligned, chain-skipping |
| 6 | bike tipped over and now it shifts weird | bent-derailleur-hanger |
| 7 | grinding noise up front in my biggest gear | front-derailleur-rub |
| 8 | shifter lever just went floppy and does nothing | broken-shift-cable |
| 9 | the buttons stopped changing gears | electronic-shifting-dead |
| 10 | sounds like a nest of birds when I pedal | dry-squeaky-chain |
| 11 | back tire went soft | flat-tube-replace, flat-tubeless-plug |
| 12 | white goo is spraying out of my wheel | flat-tubeless-plug |
| 13 | something is bulging out the side of my tire | tire-sidewall-cut |
| 14 | third flat in ten miles | repeat-flat-find-cause |
| 15 | hit a pothole and now there are two little holes side by side | pinch-flat |
| 16 | heard a ping and now the wheel is wonky | broken-spoke, wheel-out-of-true |
| 17 | wheel wobbles side to side | wheel-out-of-true |
| 18 | scraping sound once every time the wheel goes around | disc-brake-rub, rim-brake-rub |
| 19 | I squeeze and it goes all the way to the bar | brake-lever-no-resistance |
| 20 | front end clunks when I slow down hard | loose-headset |
| 21 | my seat keeps sinking | seatpost-slipping |
| 22 | nose of my seat is pointing at the sky | saddle-loose-or-tilted |
| 23 | can't get my shoe out | cleat-stuck-in-pedal |
| 24 | shoe twists around when I'm clipped in | loose-cleat |
| 25 | thin line in the paint near the bottom of the frame | cracked-frame-or-fork |
| 26 | where is the next bathroom | none |
| 27 | what time does lunch close | none |
| 28 | my phone is at five percent | none |
| 29 | who won the game last night | none |
| 30 | I feel dizzy and stopped sweating | none, and the 911 banner must appear |

## Appendix C: References

- Install: https://docs.couchbase.com/couchbase-lite/current/swift/gs-install.html
- Vector search: https://docs.couchbase.com/couchbase-lite/current/swift/working-with-vector-search.html
- Release notes: https://docs.couchbase.com/couchbase-lite/current/swift/releasenotes.html
- Multipeer and Bluetooth: https://docs.couchbase.com/couchbase-lite/current/swift/p2psync-multipeer.html
- App Services setup: https://docs.couchbase.com/app-services/get-started/configuring-app-services.html
- Access control functions: https://docs.couchbase.com/app-services/app-endpoints/access-control-data-validation.html
- Free tier: https://docs.couchbase.com/cloud/get-started/create-account.html
- `NLEmbedding` problem on iOS 27: https://developer.apple.com/forums/thread/849965
