# Stretch: Bluetooth relay, written answers (section 11)

Not built. Section 11 says not to start without approval and to answer these questions first.
These are design answers, not tested results.

## 1. Can a document received from a peer be pushed on to App Services by that phone?

Mechanically, yes in principle: a document that the Multipeer Replicator writes into the relaying
phone's `requests` collection is an ordinary local document, and that collection is also in the
phone's App Services replicator, so it would be queued for push. The docs do not say whether peer
replicated revisions are pushed upstream or how their revision history interacts with the server.
This must be tested with two iPhones before relying on it. Logged as an open question in
`docs/dx-notes.md`.

## 2. The section 8 rule would reject that push. What is the safe alternative?

The `requests` function calls `requireUser(doc.riderId)`, so `rider2`'s phone cannot push
`rider1`'s request. Loosening that rule would let any rider forge requests for anyone. Safer:

- Put relayed requests in a separate collection, `relayed_requests`, with its own function that
  accepts writes from any authenticated rider but only routes the doc to the `sag` channel (never to
  a rider channel), and only accepts a fixed shape.
- Have the stranded phone sign the request (Ed25519 key created at sign-in; public key registered on
  the user document by an App Services function or a small backend). The dispatcher screen marks a
  relayed request as "relayed, signature verified" or "unverified". Dispatchers treat it as a lead,
  not a confirmed rider identity.
- The relaying phone never reads or shows it: it stays out of any query the UI runs.

## 3. The relay puts a rider's location on a stranger's phone. How is it protected and deleted?

- Encrypt the relayed payload (note and location) to the SAG team's public key, so the relaying phone
  stores ciphertext only. Only the routing fields stay in the clear.
- Time-to-live: the relaying phone purges the document once the push succeeds (document replication
  event) or after 2 hours, whichever comes first. Use `purge`, not `delete`, so nothing syncs back.
- The relaying rider opts in once ("Carry SOS messages for other riders"), off by default.

## 4. How does the stranded rider learn that the request arrived?

The same way as today: a `dispatch::<id>` document from the SAG team. If it comes back through a
peer, the stranded rider's status moves to "SAG has your request." Until then the status must stay
honest: add a row "Passed to another rider's phone. Not sent yet." when a peer replication confirms
the handoff, and never show "Sent" for a relayed request until a dispatch document arrives.
