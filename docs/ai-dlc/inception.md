# Inception

## Intent

From `REQUIREMENTS.md` section 1: a cyclist breaks down on a supported ride, often with no signal.
SAG Wagon lets them (1) find the right repair guide offline by describing the problem in plain
words, and (2) send their location to the SAG team and see an honest status while they wait.
The demo shows on-device vector search, offline-first storage and cloud sync, each doing a job the
rider needs, in about three minutes.

## How this run was set up (2026-12-15)

Matt asked Claude (through a Claude project thread, 2026-12-15 4:26 PM CT) to use this repository
and "implement this plan as fully without me as possible", including signing up for and configuring
Couchbase Capella. That instruction **overrides section 0's "stop for approval at each milestone"
rule** for this run. Claude kept moving through the milestones and records below and in
`decisions.md` everything that was done **without** Matt's approval, so he can review it afterwards.

Limits Claude stated at the start: no credit card or payment steps; steps that need a physical
iPhone or Matt's hands stay with him.

## Clarifying questions and answers

Only questions that were actually asked are listed.

| # | Date | Question (Claude) | Answer (Matt) |
|---|---|---|---|
| 1 | 2026-12-15 | Which account should I use to sign up for Couchbase Capella: GitHub, Google, or will you sign up yourself? | "Sign up with GitHub" (decision card). |

## Questions Claude chose not to ask (decided and logged instead)

Section 0 rule 5 says "ask, do not invent product behavior." Because Matt asked for an autonomous
run, these were decided by Claude, marked **Not approved** in `decisions.md`, and should be reviewed:

- D-007: a dispatch state outranks "not pushed" for a later rider edit.
- D-008: "Acknowledge" on a stand-down row writes dispatch state `closed`.
- D-009: the keyword baseline ORs the rider's words.
- D-012: Demo location is on by default (mile 62.4) until turned off in Settings.
