#!/usr/bin/env python3
"""reflow_transcript.py <transcript.txt> [--width N]

whisper writes one short line per utterance, which is expensive to read into a
model's context. This joins everything into paragraphs of roughly --width
characters (default 2000) and strips timestamps if present.

    python3 reflow_transcript.py "Transcripts/Lecture 1.txt" > work/L1.txt
"""
import argparse
import re
import sys
import textwrap

TIMESTAMP = re.compile(r"^\s*\[?\d{2}:\d{2}:\d{2}[.,]\d{3}\s*-->.*?\]?\s*")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("path")
    ap.add_argument("--width", type=int, default=2000)
    args = ap.parse_args()

    try:
        raw = open(args.path, encoding="utf-8", errors="replace").read()
    except OSError as exc:
        sys.exit(str(exc))

    lines = []
    for line in raw.splitlines():
        line = TIMESTAMP.sub("", line).strip()
        if line:
            lines.append(line)

    text = " ".join(lines)
    text = re.sub(r"\s+", " ", text).strip()
    if not text:
        sys.exit("transcript is empty after cleaning")
    try:
        print("\n".join(textwrap.wrap(text, args.width)))
    except BrokenPipeError:  # e.g. piped into head
        pass


if __name__ == "__main__":
    main()
