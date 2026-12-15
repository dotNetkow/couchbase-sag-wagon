# Developer experience notes

Short log of anything in the Couchbase docs or SDK that was confusing, wrong, or missing.

1. **`channel()` arity.** The REQUIREMENTS starting function calls `channel(a, b)`. The access
   control page documents one argument (string or array). Unclear whether extra arguments are
   silently ignored. Used an array.
   <https://docs.couchbase.com/app-services/app-endpoints/access-control-data-validation.html>
2. **`requireRole` prefix.** The App Services page shows `requireRole("role:editor")`, but the
   `role:` prefix is the form used for granting access to a role, not for requiring one. Needs a
   clear note on the page. Verification pending in the Test Function panel.
3. **Vector search page has no "enable the extension" sample** in the Swift code tabs; it defers to
   the install page. A one-line `try Extension.enableVectorSearch()` sample next to the index sample
   would help, since forgetting it fails at index creation.
   <https://docs.couchbase.com/couchbase-lite/current/swift/working-with-vector-search.html>
4. **No documented way to check "index trained"** on the vector search page (no `isTrained`, no
   `explain()` example). The app logs `query.explain()` instead.
5. **Per-collection replicator type is not documented.** `replicatorType` is on
   `ReplicatorConfiguration` only. Pull-only for one collection needs a push filter that always
   returns false. The replication page should say this.
   <https://docs.couchbase.com/couchbase-lite/current/swift/replication.html>
6. **Multipeer + App Services relay**: the docs don't say whether a document received from a peer is
   pushed on to App Services by the receiving device (see `docs/bluetooth-relay.md`).
7. **Public REST URL with several linked collections.** The App Services setup page shows appending
   `/docid` to the public endpoint for a one-collection example; it doesn't show the keyspace form
   for an endpoint with several linked collections. Verification pending against the live endpoint.
   <https://docs.couchbase.com/app-services/get-started/configuring-app-services.html>
