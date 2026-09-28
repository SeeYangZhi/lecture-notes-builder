#!/usr/bin/env bash
# transcribe_local.sh <lectures-folder> [model]
#
# Transcribes every video under <lectures-folder> with whisper.cpp, writing
# "<lectures-folder>/Transcripts/<video name>.txt". Resumable: videos whose
# .txt already exists are skipped. Builds whisper.cpp and downloads the model
# on first run (Metal on macOS, CUDA if nvcc is present, else CPU).
#
#   bash transcribe_local.sh "~/Courses/CS5224/Lectures"
#   bash transcribe_local.sh "~/Courses/CS5224/Lectures" base.en   # faster, less accurate
set -euo pipefail

ROOT="${1:?usage: transcribe_local.sh <lectures-folder> [model]}"
MODEL="${2:-large-v3-turbo}"
WHISPER_DIR="${WHISPER_DIR:-$HOME/whisper.cpp}"
BIN="$WHISPER_DIR/build/bin/whisper-cli"
MODEL_PATH="$WHISPER_DIR/models/ggml-$MODEL.bin"
OUT="$ROOT/Transcripts"

command -v ffmpeg >/dev/null || { echo "ffmpeg not found (brew install ffmpeg / apt install ffmpeg)"; exit 1; }

if [ ! -x "$BIN" ]; then
  echo "==> building whisper.cpp in $WHISPER_DIR (one-time, ~5-10 min)"
  command -v cmake >/dev/null || { echo "cmake not found (brew install cmake / apt install cmake)"; exit 1; }
  [ -d "$WHISPER_DIR" ] || git clone --depth 1 https://github.com/ggml-org/whisper.cpp.git "$WHISPER_DIR"
  FLAGS=""
  if [ "$(uname -s)" = "Darwin" ]; then
    FLAGS="-DGGML_METAL=1"
  elif command -v nvcc >/dev/null; then
    FLAGS="-DGGML_CUDA=1"
  fi
  ( cd "$WHISPER_DIR" && cmake -B build $FLAGS && cmake --build build -j --config Release )
fi

if [ ! -f "$MODEL_PATH" ]; then
  echo "==> downloading model $MODEL"
  ( cd "$WHISPER_DIR" && sh ./models/download-ggml-model.sh "$MODEL" )
fi

mkdir -p "$OUT"
shopt -s nullglob nocaseglob globstar

for video in "$ROOT"/**/*.{mp4,mkv,mov,m4v,avi,webm}; do
  [ -f "$video" ] || continue
  name="$(basename "${video%.*}")"
  target="$OUT/$name.txt"
  if [ -f "$target" ]; then
    echo "==> skip (already done): $name"
    continue
  fi
  echo "==> $name"
  wav="$(mktemp "${TMPDIR:-/tmp}/whisper_XXXXXX.wav")"
  trap 'rm -f "$wav"' EXIT
  ffmpeg -nostdin -y -loglevel error -i "$video" -vn -ac 1 -ar 16000 -c:a pcm_s16le "$wav"
  "$BIN" -m "$MODEL_PATH" -f "$wav" -otxt -of "$OUT/$name" --no-prints
  rm -f "$wav"
  words=$(wc -w < "$target" | tr -d ' ')
  echo "    $target ($words words)"
done

echo "==> done. Transcripts in: $OUT"
