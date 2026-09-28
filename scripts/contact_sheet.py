#!/usr/bin/env python3
"""contact_sheet.py <deck.pdf> <pages> <out.png> [--dpi N] [--cols N]

Render selected pages of a PDF into one contact sheet so an agent can LOOK at
the slides before captioning them.

    python3 contact_sheet.py deck.pdf 8,11,13-16 sheet.png
    python3 contact_sheet.py notes.pdf 1-99 check.png --dpi 40 --cols 3

Needs poppler-utils (pdftoppm) and Pillow.
"""
import argparse
import pathlib
import subprocess
import sys
import tempfile

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow is required: pip install pillow")


def parse_pages(spec: str) -> list[int]:
    pages: list[int] = []
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            a, b = part.split("-", 1)
            pages.extend(range(int(a), int(b) + 1))
        else:
            pages.append(int(part))
    return pages


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("pdf")
    ap.add_argument("pages", help="e.g. 8,11,13-16")
    ap.add_argument("out")
    ap.add_argument("--dpi", type=int, default=45,
                    help="45 is readable for slides; 40 is enough to check a finished PDF")
    ap.add_argument("--cols", type=int, default=3)
    args = ap.parse_args()

    pdf = pathlib.Path(args.pdf)
    if not pdf.is_file():
        sys.exit(f"no such file: {pdf}")
    pages = parse_pages(args.pages)
    if not pages:
        sys.exit("no pages selected")

    images = []
    with tempfile.TemporaryDirectory() as tmp:
        for p in pages:
            stem = f"{tmp}/p{p}"
            subprocess.run(
                ["pdftoppm", "-r", str(args.dpi), "-f", str(p), "-l", str(p),
                 "-png", "-singlefile", str(pdf), stem],
                check=True, capture_output=True)
            images.append(Image.open(stem + ".png").copy())

    w, h = images[0].size
    cols = min(args.cols, len(images))
    rows = (len(images) + cols - 1) // cols
    sheet = Image.new("RGB", (w * cols, h * rows), "white")
    for i, im in enumerate(images):
        if im.size != (w, h):
            im = im.resize((w, h))
        sheet.paste(im, ((i % cols) * w, (i // cols) * h))
    sheet.save(args.out)
    print(f"{args.out}  {sheet.size[0]}x{sheet.size[1]}  ({len(images)} pages)")


if __name__ == "__main__":
    main()
