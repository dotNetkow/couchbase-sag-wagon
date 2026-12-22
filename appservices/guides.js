// Access control and data validation function for sag.guides.
// Read: everyone (public channel "!"). Write: sag role only.
// Guides are normally loaded straight into the bucket by an admin (import),
// which bypasses requireRole; riders' phones never push guides.
function (doc, oldDoc, meta) {
  requireRole("sag");
  if (!doc._deleted) {
    if (!doc.title || !Array.isArray(doc.steps)) {
      throw({forbidden: "guide needs title and steps"});
    }
  }
  channel("!");
}
