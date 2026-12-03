#!/usr/bin/env python3
"""clean_transcript.py <transcript.txt> [-o OUT] [--plain]

Remove consecutive duplicate lines from a whisper.cpp transcript. Whisper tends
to repeat the last line over and over during silence or applause; this drops
the repeats and keeps everything else.

    python3 clean_transcript.py transcript.txt              # -> transcript.clean.txt
    python3 clean_transcript.py transcript.txt -o out.txt
    python3 clean_transcript.py transcript.txt --plain      # also strip [timestamps]

Lines are compared ignoring timestamps, so "[00:01 --> 00:03] Okay." followed
by "[00:03 --> 00:05] Okay." counts as a repeat. A blank line resets the
comparison.
"""
import argparse
import re
import sys
from pathlib import Path

TIMESTAMP_RE = re.compile(r"^\[[\d:.,]+\s*-->\s*[\d:.,]+\]\s*(.*)")


def clean(lines: list[str], plain: bool = False) -> list[str]:
    out: list[str] = []
    last_text = None
    for line in lines:
        stripped = line.rstrip("\n")
        if not stripped.strip():
            last_text = None  # text after a gap is never suppressed
            if not plain:
                out.append("")
            continue
        match = TIMESTAMP_RE.match(stripped)
        text = match.group(1).strip() if match else stripped.strip()
        if text == last_text:
            continue
        last_text = text
        out.append(text if (plain or not match) else stripped)
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description="Remove repeated lines from whisper transcripts")
    ap.add_argument("input")
    ap.add_argument("-o", "--output", help="default: <input>.clean.txt beside the input")
    ap.add_argument("--plain", action="store_true", help="strip timestamps as well")
    args = ap.parse_args()

    src = Path(args.input)
    if not src.is_file():
        sys.exit(f"no such file: {src}")

    lines = src.read_text(encoding="utf-8", errors="replace").splitlines()
    cleaned = clean(lines, plain=args.plain)
    dst = Path(args.output) if args.output else src.with_name(f"{src.stem}.clean.txt")
    dst.write_text("\n".join(cleaned) + "\n", encoding="utf-8")

    before = sum(1 for l in lines if l.strip())
    after = sum(1 for l in cleaned if l.strip())
    print(f"{dst}  {before} lines -> {after} lines ({before - after} repeats removed)")


if __name__ == "__main__":
    main()
