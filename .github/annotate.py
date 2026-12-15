"""Prints stdin as GitHub Actions annotations (chunks of ~60 KB), so results
can be read through the checks API without downloading artifacts."""
import sys
level, title = sys.argv[1], sys.argv[2]
text = sys.stdin.read().strip() or "(empty)"
def esc(s): return s.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
chunks = [text[i:i + 60000] for i in range(0, len(text), 60000)]
for n, c in enumerate(chunks, 1):
    print(f"::{level} title={title} {n}/{len(chunks)}::{esc(c)}")
