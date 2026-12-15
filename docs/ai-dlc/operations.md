# Operations

## Setup

See `README.md` (build) and `docs/capella-setup.md` (Capella). What was actually configured by Claude
in Capella during the autonomous run, and when, is logged here.

| Date (CT) | What | Who | Approved by Matt? |
|---|---|---|---|
| 2026-12-15 | Started Capella sign-up with Matt's GitHub account in the Claude desktop browser | Claude | Yes (decision card) |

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
