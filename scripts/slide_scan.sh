#!/usr/bin/env bash
# slide_scan.sh <deck.pdf>
# Per page: visible text characters and number of embedded images wider than
# 150 px. Pages with 2+ images are usually diagram slides worth embedding
# (a template logo counts as 1). Pages with lots of text and 1 image are
# ordinary bullet slides -- write those out as prose instead.
set -euo pipefail

DECK="${1:?usage: slide_scan.sh <deck.pdf>}"
[ -f "$DECK" ] || { echo "no such file: $DECK" >&2; exit 1; }

NP=$(pdfinfo "$DECK" | awk '/^Pages:/ {print $2}')
printf 'page\tchars\timages\n'
for p in $(seq 1 "$NP"); do
  chars=$(pdftotext -f "$p" -l "$p" "$DECK" - 2>/dev/null | tr -d ' \n' | wc -c | tr -d ' ')
  imgs=$(pdfimages -f "$p" -l "$p" -list "$DECK" 2>/dev/null | tail -n +3 | awk '$4>150' | wc -l | tr -d ' ')
  printf '%s\t%s\t%s\n' "$p" "$chars" "$imgs"
done

echo
echo "suggested figure pages (2+ images):"
for p in $(seq 1 "$NP"); do
  imgs=$(pdfimages -f "$p" -l "$p" -list "$DECK" 2>/dev/null | tail -n +3 | awk '$4>150' | wc -l | tr -d ' ')
  [ "$imgs" -ge 2 ] && printf '%s,' "$p"
done
echo
