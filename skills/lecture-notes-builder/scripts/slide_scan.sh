#!/usr/bin/env bash
# slide_scan.sh <deck.pdf>
#
# Per page: visible text characters, embedded images, and how many of those
# images are *figures* rather than slide-template furniture. Pages with at
# least one figure are diagram slides worth embedding; pages that are mostly
# text are ordinary bullet slides -- write those out as prose instead.
#
# An image counts as template furniture (a logo, a banner) when the same image
# appears on more than a third of the pages. Soft masks and stencils, which
# pdfimages lists as separate rows, are not counted at all, and neither are
# images narrower than 150 px.
#
# This only sees raster images. A diagram drawn as vector shapes shows up as a
# page with few characters and no images, so look at the contact sheet as well.
set -euo pipefail

DECK="${1:?usage: slide_scan.sh <deck.pdf>}"
[ -f "$DECK" ] || { echo "no such file: $DECK" >&2; exit 1; }

NP=$(pdfinfo "$DECK" | awk '/^Pages:/ {print $2}')
[ -n "$NP" ] && [ "$NP" -gt 0 ] || { echo "could not read page count: $DECK" >&2; exit 1; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/slide_scan.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# One row per real image: page, then a signature that is identical wherever the
# same image is reused (width, height, encoding, stored size).
pdfimages -list "$DECK" 2>/dev/null \
  | awk 'NR > 2 && $3 == "image" && $4 > 150 {print $1 "\t" $4 "x" $5 "/" $9 "/" $(NF-1)}' \
  > "$TMP/images.tsv" || true

for p in $(seq 1 "$NP"); do
  chars=$(pdftotext -f "$p" -l "$p" "$DECK" - 2>/dev/null | tr -d ' \n\f' | wc -c | tr -d ' ')
  printf '%s\t%s\n' "$p" "$chars"
done > "$TMP/chars.tsv"

awk -F'\t' -v np="$NP" '
  FILENAME == ARGV[1] {
    imgs[$1]++
    key = $1 SUBSEP $2
    if (!(key in seen)) { seen[key] = 1; pages_with[$2]++ }
    sig[$1, imgs[$1]] = $2
    next
  }
  { chars[$1] = $2 }
  END {
    threshold = np / 3
    if (threshold < 2) threshold = 2      # a short deck cannot have a template
    printf "page\tchars\timages\tfigures\n"
    list = ""
    for (p = 1; p <= np; p++) {
      figs = 0
      for (i = 1; i <= imgs[p]; i++) if (pages_with[sig[p, i]] <= threshold) figs++
      printf "%d\t%d\t%d\t%d\n", p, chars[p], imgs[p] + 0, figs
      if (figs >= 1) list = list (list == "" ? "" : ",") p
    }
    printf "\nsuggested figure pages (1+ figure):\n%s\n", list
  }
' "$TMP/images.tsv" "$TMP/chars.tsv"
