"""Builds SagWagon/Resources/guides.json from guides_source.py."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from guides_source import G

root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
out = []
for x in G:
    assert len(x["steps"]) <= 8, x["slug"]
    out.append({
        "_id": "guide::" + x["slug"], "title": x["title"], "summary": x["summary"],
        "phrases": x["phrases"], "steps": x["steps"], "tools": x["tools"],
        "requiredParts": x["requiredParts"], "minutes": x["minutes"],
        "rideability": x["rideability"], "contentVersion": 1,
    })
assert len(out) == 40, len(out)
path = os.path.join(root, "SagWagon", "Resources", "guides.json")
with open(path, "w") as f:
    json.dump(out, f, indent=2)
    f.write("\n")
print(f"wrote {len(out)} guides, {sum(len(x['phrases']) for x in out)} phrases -> {path}")
