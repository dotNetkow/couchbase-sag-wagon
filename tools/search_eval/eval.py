"""Fast search-quality check in Python, used to calibrate the distance cutoff.

Runs all-MiniLM-L6-v2 with sentence-transformers (mean pooling, normalized:
same as the app), embeds every guide phrase, and applies the app's ranking:
15 nearest phrases by cosine distance, best distance per guide, top 3,
cutoff. This is an exact search; the app uses the Couchbase Lite vector index
(4 centroids, all 4 probed), which at this size returns the same neighbors.
The authoritative numbers come from SagWagonTests/SearchQualityTests on the
iOS Simulator.

Usage: python3 tools/search_eval/eval.py [--cutoff 0.55] [--out file.md]
"""
import argparse, json, os, sys
import numpy as np
from sentence_transformers import SentenceTransformer

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

def load():
    guides = json.load(open(os.path.join(ROOT, "SagWagon/Resources/guides.json")))
    queries = json.load(open(os.path.join(ROOT, "tools/search_eval/queries.json")))
    return guides, queries

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cutoff", type=float, default=None)
    ap.add_argument("--out", default=None)
    args = ap.parse_args()
    guides, queries = load()
    model = SentenceTransformer("sentence-transformers/all-MiniLM-L6-v2", device="cpu")
    texts, owners = [], []
    for g in guides:
        for p in g["phrases"]:
            texts.append(p); owners.append(g["_id"][7:])
    P = model.encode(texts, normalize_embeddings=True, batch_size=64)

    def search(q):
        v = model.encode([q], normalize_embeddings=True)[0]
        d = 1 - P @ v
        idx = np.argsort(d)[:15]
        best = {}
        for i in idx:
            if owners[i] not in best or d[i] < best[owners[i]][0]:
                best[owners[i]] = (float(d[i]), texts[i])
        return sorted(((k, v[0], v[1]) for k, v in best.items()), key=lambda x: x[1])

    # Calibrate on our own queries only.
    on, off = [], []
    for item in queries["calibration"]:
        res = search(item["q"])
        if item["accept"]:
            ds = [d for g, d, _ in res if g in item["accept"]]
            on.append(min(ds) if ds else 1.0)
        else:
            off.append(res[0][1])
    cand = sorted(set([round(x, 3) for x in on + off] + [0.4 + i * 0.01 for i in range(40)]))
    def calib_score(c):
        return sum(d <= c for d in on) + sum(d > c for d in off)
    best_score = max(calib_score(c) for c in cand)
    good = [c for c in cand if calib_score(c) == best_score]
    suggested = round((min(good) + max(good)) / 2, 3)
    cutoff = args.cutoff if args.cutoff is not None else suggested

    lines = []
    lines.append(f"Calibration: on-topic best distances {sorted(round(x,3) for x in on)}")
    lines.append(f"Calibration: off-topic best distances {sorted(round(x,3) for x in off)}")
    lines.append(f"Suggested cutoff {suggested} (range {min(good):.3f}..{max(good):.3f}); using {cutoff}")
    lines.append("")
    lines.append("| # | Query | Accept | Top 3 (distance) | Top 1 | Top 3 |")
    lines.append("|---|---|---|---|---|---|")
    top1 = top3 = rejected = 0
    for n, item in enumerate(queries["appendixB"], 1):
        res = [r for r in search(item["q"]) if r[1] <= cutoff][:3]
        shown = ", ".join(f"{g} ({d:.3f})" for g, d, _ in res) or "No good match"
        if item["accept"]:
            t1 = bool(res) and res[0][0] in item["accept"]
            t3 = any(g in item["accept"] for g, _, _ in res)
            top1 += t1; top3 += t3
            lines.append(f"| {n} | {item['q']} | {', '.join(item['accept'])} | {shown} | {'yes' if t1 else 'no'} | {'yes' if t3 else 'no'} |")
        else:
            ok = not res
            rejected += ok
            lines.append(f"| {n} | {item['q']} | none | {shown} | {'rejected' if ok else 'NOT rejected'} | |")
    lines.append("")
    lines.append(f"Top 1: {top1}/25. Top 3: {top3}/25 (goal 22). Off-topic rejected: {rejected}/5 (goal 4).")
    out = "\n".join(lines)
    print(out)
    if args.out:
        open(args.out, "w").write(out + "\n")

if __name__ == "__main__":
    main()
