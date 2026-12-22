// Access control and data validation function for sag.requests.
// Write: only the rider named in riderId. The sag role may delete.
// Read: that rider's channel and the "sag" channel.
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
  if (doc.intent !== "needs_help" && doc.intent !== "rolling_again") {
    throw({forbidden: "intent must be needs_help or rolling_again"});
  }
  requireUser(doc.riderId);
  channel(["rider-" + doc.riderId, "sag"]);
}
