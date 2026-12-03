#!/usr/bin/env python3
"""reflow_transcript.py <transcript.txt> [--width N]

whisper writes one short line per utterance, which is expensive to read into a
model's context. This joins everything into paragraphs of roughly --width
characters (default 2000) and strips timestamps if present: whisper's
"[00:00:00.000 --> 00:00:04.000] text" lines, and SRT / WebVTT cue headers and
cue numbers.

    python3 reflow_transcript.py "Transcripts/Lecture 1.txt" > work/L1.txt
"""
import argparse
import re
import sys
import textwrap

_TIME = r"(?:\d{1,2}:)?\d{1,2}:\d{2}[.,]\d{1,3}"
# A whole cue header, optionally bracketed, with any trailing WebVTT settings.
TIMESTAMP = re.compile(rf"^\s*\[?\s*{_TIME}\s*-->\s*{_TIME}\s*\]?")
CUE_ONLY = re.compile(rf"^\s*\[?\s*{_TIME}\s*-->\s*{_TIME}\s*\]?(\s+\S+:\S+)*\s*$")


def clean_lines(raw: str) -> list[str]:
    src = raw.splitlines()
    out: list[str] = []
    for i, line in enumerate(src):
        stripped = line.strip()
        if not stripped or stripped == "WEBVTT":
            continue
        # An SRT cue number is a bare integer directly above a cue header.
        if stripped.isdigit() and i + 1 < len(src) and CUE_ONLY.match(src[i + 1]):
            continue
        if CUE_ONLY.match(line):
            continue
        text = TIMESTAMP.sub("", line).strip()
        if text:
            out.append(text)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("path")
    ap.add_argument("--width", type=int, default=2000)
    args = ap.parse_args()

    try:
        with open(args.path, encoding="utf-8", errors="replace") as fh:
            raw = fh.read()
    except OSError as exc:
        sys.exit(str(exc))

    text = re.sub(r"\s+", " ", " ".join(clean_lines(raw))).strip()
    if not text:
        sys.exit("transcript is empty after cleaning")
    try:
        print("\n".join(textwrap.wrap(text, args.width)))
    except BrokenPipeError:  # e.g. piped into head
        pass


if __name__ == "__main__":
    main()
