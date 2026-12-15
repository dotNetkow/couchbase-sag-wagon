#!/usr/bin/env bash
# Downloads all-MiniLM-L6-v2 (Apache-2.0) into SagWagon/Resources/MiniLM so it
# is bundled in the app. The app never downloads it at run time.
set -euo pipefail
cd "$(dirname "$0")/.."
DEST="SagWagon/Resources/MiniLM"
REV="${MINILM_REVISION:-main}"  # pin a commit hash here once verified
BASE="https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2/resolve/${REV}"
mkdir -p "$DEST/1_Pooling"
for f in config.json model.safetensors tokenizer.json tokenizer_config.json vocab.txt \
         special_tokens_map.json modules.json sentence_bert_config.json 1_Pooling/config.json; do
  if [ ! -s "$DEST/$f" ]; then
    echo "Downloading $f"
    curl -fsSL --retry 3 -o "$DEST/$f" "$BASE/$f"
  fi
done
du -sh "$DEST"
