// Access control and data validation function for sag.dispatches.
// Write: sag role only. Read: the rider it belongs to and the "sag" channel.
function (doc, oldDoc, meta) {
  requireRole("sag");
  if (doc._deleted) {
    return;
  }
  if (!doc.riderId || !doc.requestId) {
    throw({forbidden: "riderId and requestId are required"});
  }
  if (oldDoc && !oldDoc._deleted && oldDoc.riderId !== doc.riderId) {
    throw({forbidden: "riderId cannot change"});
  }
  var states = ["received", "en_route", "arrived", "closed"];
  if (states.indexOf(doc.state) < 0) {
    throw({forbidden: "bad state"});
  }
  channel(["rider-" + doc.riderId, "sag"]);
}
