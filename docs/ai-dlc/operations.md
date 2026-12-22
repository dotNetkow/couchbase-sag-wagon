# Operations

## Setup

See `README.md` (build) and `docs/capella-setup.md` (Capella). What was actually configured by Claude
in Capella during the autonomous run, and when, is logged here.

| Date (CT) | What | Who | Approved by Matt? |
|---|---|---|---|
| 2026-12-15 | Started Capella sign-up with Matt's GitHub account in the Claude desktop browser | Claude | Yes (decision card) |
| 2026-12-15 6:39 PM | Finished sign-up (GitHub Authorize click) | Matt | n/a |
| 2026-12-15 6:41 PM | Created cluster `sag-wagon`: Free option, AWS US East (Ohio), Couchbase 8.0.4, estimated cost FREE. The other option, Single Node, said "requires credit card" and was not chosen. Free tier also created the `travel-sample` bucket. | Claude | No (covered by his ask to configure Capella) |
| 2026-12-15 6:45 PM | Created bucket `sag-wagon` (100 MiB, defaults), scope `sag`, collections `guides`, `requests`, `dispatches` | Claude | No |
| 2026-12-15 6:46 PM | Loaded 40 guides into `sag.guides` with SQL++ `UPSERT` from `guides.json` (count check: 40) | Claude | No |
| 2026-12-15 6:47 PM | Created App Service `sag-wagon`, linked to the cluster, Free Tier, estimated cost FREE, version 4.1.3 | Claude | No |

## Pre-demo checklist

Day before:

- [ ] Capella cluster and App Services are **on** (free tier pauses after 72 hours idle). Resume the
      App Endpoint if it shows Offline.
- [ ] `./scripts/test-access-rules.sh` prints "All access rules hold."
- [ ] Fresh install on the iPhone, open once, airplane mode on, Wi-Fi off: Ready for offline is all
      green except "Last sync".
- [ ] Run the section 13 script three times in a row.

Hour before:

- [ ] iPhone charged; Simulator running dispatch signed in as `sag1`.
- [ ] Rider phone signed in as `rider1`, Demo location on at mile 62.4.
- [ ] Settings > Debug > Reset demo on both, then `./scripts/purge-event-data.sh`.
- [ ] Airplane mode on, **and Wi-Fi off**.

## Physical iPhone checks for Matt (M0, M1, M3)

1. `./scripts/fetch-model.sh && xcodegen`, open in Xcode, set your team, run on the iPhone once.
2. Delete the app, turn on airplane mode and Wi-Fi off, install again from Xcode (cable), open it.
   Ready for offline should show guides, phrases embedded, model loaded, test search pass.
   This is the M0 "no network on a fresh install" check.
3. Run the `SagWagonTests` scheme on the iPhone and paste the `M0|` and `SEARCH|` console lines into
   `docs/search-results.md` under "Physical iPhone".
4. Force-quit right after Request SAG, reopen: the request and its status must still be there.

## Known issues

- None confirmed on device yet. See `units.md` for what is unverified.
- 2026-12-16: Created App Endpoint `sag-wagon` (bucket sag-wagon, scope sag, collections guides, requests, dispatches). Public URL: `wss://na4srygoec29iyxv.apps.cloud.couchbase.com:4984/sag-wagon`. Not approved by Matt in advance (autonomous run).
- 2026-12-16: Pasted appservices/guides.js, requests.js, dispatches.js as custom access functions and resumed the endpoint (Online).
- 2026-12-16: Test Function panel results: guides as sag1 (role sag) -> channel `!`; guides as rider1 -> 403 missing role; requests by owner -> channels rider-rider1, sag; requests by rider2 -> 403 wrong user; bad intent -> 403; dispatch by rider1 -> 403 missing role; dispatch by sag1 -> channels rider-rider1, sag.
- 2026-12-16: Created App Role `sag` with admin channel `sag` on requests and dispatches.
- 2026-12-16: App users need passwords, which Claude does not type. Asked Matt to enter them for rider1, rider2, sag1.
- 2026-12-20: Guides resync confirmed done. Checked through the Couchbase MCP server (read-only): all 40 guides in `sag.guides` are in channel `!`, and their IDs match `guides.json`.
