#!/usr/bin/env bash
# transcribe -- turn lecture videos into text with whisper.cpp, locally.
#
#   transcribe <video>                     -> "<video name> - transcript.txt" beside it
#   transcribe <video> -o out.txt          -> out.txt
#   transcribe <folder>                    -> every video under it, recursively, into
#                                             "<folder>/Transcripts/<video name>.txt"
#
# Options:
#   -o, --output FILE   output path (single video only)
#   -m, --model NAME    whisper model (default: large-v3-turbo; base.en is faster)
#   -l, --language CODE spoken language, or "auto" (default: en)
#       --no-vad        do not use voice-activity detection
#       --force         redo videos whose transcript already exists
#       --setup         build whisper.cpp and download models, then exit
#   -h, --help
#
# Folder runs are resumable: a video whose transcript exists is skipped.
# whisper.cpp is built and the model downloaded on first use (Metal on macOS,
# CUDA if nvcc is present, otherwise CPU). Set WHISPER_DIR if it lives somewhere
# other than ~/whisper.cpp. Works with the bash 3.2 that ships with macOS.
set -euo pipefail

WHISPER_DIR="${WHISPER_DIR:-$HOME/whisper.cpp}"
MODEL="large-v3-turbo"
LANGUAGE="en"
VAD_NAME="silero-v5.1.2"
USE_VAD=1
FORCE=0
SETUP_ONLY=0
OUTPUT=""
INPUT=""

usage() { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "transcribe: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    -o|--output)   [ $# -ge 2 ] || die "$1 needs a value"; OUTPUT="$2"; shift 2 ;;
    -m|--model)    [ $# -ge 2 ] || die "$1 needs a value"; MODEL="$2"; shift 2 ;;
    -l|--language) [ $# -ge 2 ] || die "$1 needs a value"; LANGUAGE="$2"; shift 2 ;;
    --no-vad)      USE_VAD=0; shift ;;
    --force)       FORCE=1; shift ;;
    --setup)       SETUP_ONLY=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    --)            shift; [ $# -gt 0 ] && INPUT="$1"; break ;;
    -*)            die "unknown option: $1 (try --help)" ;;
    *)             [ -z "$INPUT" ] || die "only one video or folder at a time"; INPUT="$1"; shift ;;
  esac
done

BIN="$WHISPER_DIR/build/bin/whisper-cli"
MODEL_PATH="$WHISPER_DIR/models/ggml-$MODEL.bin"
VAD_PATH="$WHISPER_DIR/models/ggml-$VAD_NAME.bin"

setup() {
  command -v ffmpeg >/dev/null || die "ffmpeg not found (brew install ffmpeg / apt install ffmpeg)"
  if [ ! -x "$BIN" ]; then
    echo "==> building whisper.cpp in $WHISPER_DIR (one-time, 5-10 min)"
    command -v cmake >/dev/null || die "cmake not found (brew install cmake / apt install cmake)"
    [ -d "$WHISPER_DIR" ] || git clone --depth 1 https://github.com/ggml-org/whisper.cpp.git "$WHISPER_DIR"
    flags=""
    if [ "$(uname -s)" = "Darwin" ]; then
      flags="-DGGML_METAL=1"
    elif command -v nvcc >/dev/null; then
      flags="-DGGML_CUDA=1"
    fi
    # $flags is deliberately unquoted: it is empty or a single cmake flag.
    ( cd "$WHISPER_DIR" && cmake -B build $flags && cmake --build build -j --config Release )
    [ -x "$BIN" ] || die "build finished but $BIN is missing"
  fi
  if [ ! -f "$MODEL_PATH" ]; then
    echo "==> downloading model $MODEL"
    ( cd "$WHISPER_DIR" && sh ./models/download-ggml-model.sh "$MODEL" )
    [ -f "$MODEL_PATH" ] || die "model download failed: $MODEL_PATH"
  fi
  if [ "$USE_VAD" = 1 ] && [ ! -f "$VAD_PATH" ]; then
    if [ -f "$WHISPER_DIR/models/download-vad-model.sh" ]; then
      echo "==> downloading VAD model $VAD_NAME"
      ( cd "$WHISPER_DIR" && sh ./models/download-vad-model.sh "$VAD_NAME" ) || true
    fi
    if [ ! -f "$VAD_PATH" ]; then
      echo "    VAD model unavailable; continuing without VAD" >&2
      USE_VAD=0
    fi
  fi
}

TMPD=""
cleanup() { [ -n "$TMPD" ] && rm -rf "$TMPD"; return 0; }
trap cleanup EXIT

# transcribe_one <video> <output.txt>
transcribe_one() {
  video="$1"; target="$2"
  mkdir -p "$(dirname "$target")"
  wav="$TMPD/audio.wav"
  # Write to a temporary name and move into place, so an interrupted run never
  # leaves a half-written transcript that a later run would skip.
  partial="$TMPD/partial"
  rm -f "$wav" "$partial.txt"
  ffmpeg -nostdin -y -loglevel error -i "$video" -vn -ac 1 -ar 16000 -c:a pcm_s16le "$wav" \
    || die "ffmpeg could not extract audio from: $video"
  # whisper-cli is chatty on stderr even with -np; keep it for failures only.
  log="$TMPD/whisper.log"
  ok=1
  if [ "$USE_VAD" = 1 ]; then
    "$BIN" -m "$MODEL_PATH" -f "$wav" -l "$LANGUAGE" -otxt -of "$partial" -np \
      --vad --vad-model "$VAD_PATH" >/dev/null 2>"$log" || ok=0
  else
    "$BIN" -m "$MODEL_PATH" -f "$wav" -l "$LANGUAGE" -otxt -of "$partial" -np \
      >/dev/null 2>"$log" || ok=0
  fi
  if [ "$ok" = 0 ] || [ ! -f "$partial.txt" ]; then
    cat "$log" >&2
    die "whisper-cli failed on: $video"
  fi
  mv "$partial.txt" "$target"
  rm -f "$wav"
  words=$(wc -w < "$target" | tr -d ' ')
  echo "    $target ($words words)"
}

if [ "$SETUP_ONLY" = 1 ]; then
  setup
  echo "==> ready: $BIN"
  exit 0
fi

[ -n "$INPUT" ] || { usage >&2; exit 1; }
INPUT="${INPUT%/}"
[ -e "$INPUT" ] || die "no such file or folder: $INPUT"

setup
TMPD="$(mktemp -d "${TMPDIR:-/tmp}/transcribe.XXXXXX")"

if [ -f "$INPUT" ]; then
  if [ -z "$OUTPUT" ]; then
    base="$(basename "$INPUT")"
    OUTPUT="$(dirname "$INPUT")/${base%.*} - transcript.txt"
  fi
  if [ -f "$OUTPUT" ] && [ "$FORCE" = 0 ]; then
    echo "==> skip (already done, use --force to redo): $OUTPUT"
    exit 0
  fi
  echo "==> $(basename "$INPUT")"
  transcribe_one "$INPUT" "$OUTPUT"
  exit 0
fi

[ -d "$INPUT" ] || die "not a video file or a folder: $INPUT"
[ -z "$OUTPUT" ] || die "--output only applies to a single video; folder runs write to <folder>/Transcripts/"

OUT="$INPUT/Transcripts"
LIST="$TMPD/videos.txt"
find "$INPUT" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.mov' \
  -o -iname '*.m4v' -o -iname '*.avi' -o -iname '*.webm' \) \
  -not -path "$OUT/*" | LC_ALL=C sort > "$LIST"
total=$(wc -l < "$LIST" | tr -d ' ')
[ "$total" -gt 0 ] || die "no video files found under: $INPUT"

# Two videos with the same name in different folders would overwrite each other.
dupes=$(while IFS= read -r v; do b="$(basename "$v")"; echo "${b%.*}"; done < "$LIST" | LC_ALL=C sort | uniq -d)
[ -z "$dupes" ] || die "these video names occur more than once, so their transcripts would collide: $(echo "$dupes" | tr '\n' ';')"

n=0; done_count=0; skipped=0
while IFS= read -r video; do
  n=$((n + 1))
  base="$(basename "$video")"
  name="${base%.*}"
  target="$OUT/$name.txt"
  if [ -f "$target" ] && [ "$FORCE" = 0 ]; then
    echo "==> [$n/$total] skip (already done): $name"
    skipped=$((skipped + 1))
    continue
  fi
  echo "==> [$n/$total] $name"
  transcribe_one "$video" "$target"
  done_count=$((done_count + 1))
done < "$LIST"

echo "==> done: $done_count transcribed, $skipped skipped. Transcripts in: $OUT"
