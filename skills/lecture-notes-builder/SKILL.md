---
name: lecture-notes-builder
description: Build detailed LaTeX/PDF lecture notes for a course by merging slide decks with lecture-recording transcripts, embedding diagram slides as figures so nothing from the slides or the spoken lecture is lost. Use when asked to make notes, revision notes or a study guide from lecture slides plus recordings or transcripts.
---

# Lecture Notes Builder

Turn a folder of lecture slide decks + recordings into one LaTeX PDF detailed enough to replace attending the lectures: every slide written out, plus everything the lecturer said around it.

**Relationship to other skills:** transcription belongs to the `lecture-transcriber` skill, which ships in the same repository. This skill owns the notes. If the user only wants a transcript, stop after step 2.

## 1. Scope and inventory

Confirm once: which lectures, one combined PDF or one per lecture, and whether transcripts already exist. If the user is away, assume all lectures and one combined PDF, and say so in the reply.

List the course folder recursively. Expect `Lecture N/` folders holding a slide deck and one or more recordings. Watch for:

- extra videos in one folder (a guest lecture, a project briefing) — transcribe them too and give them their own section;
- a slide file with **no extension** — check with `file`; it is usually still a PDF;
- decks as `.pptx` — convert with `soffice --headless --convert-to pdf` (or ask the user for a PDF export) so page-level embedding works.

**Preflight.** These are needed; check and install what is missing:

- `pdftotext`, `pdfimages`, `pdftoppm`, `pdfinfo` (poppler);
- `pdflatex` with `tcolorbox`, `titlesec`, `tabularx`, `caption`, `microtype` (TeX Live) — verify a package with `kpsewhich <pkg>.sty` rather than assuming;
- Pillow for contact sheets (`pip install pillow`, or run the script with `uv run --with pillow`);
- `ghostscript`, to shrink the source decks before the final build;
- `ffmpeg` and `cmake`, only if transcribing.

## 2. Transcripts

If transcripts do not exist yet, use the `lecture-transcriber` skill. From this skill's folder its script is a sibling:

```bash
bash ../lecture-transcriber/scripts/transcribe.sh "/path/Course/Lectures"
```

That writes one `.txt` per recording into `Lectures/Transcripts/`, skips recordings already done, and builds whisper.cpp on first use. If that skill is not installed, any plain-text transcript per recording will do.

Before reading transcripts into context, reflow them: whisper writes one short line per utterance, which wastes a lot of tokens.

```bash
python3 scripts/reflow_transcript.py "Transcripts/Lecture 1.txt" > work/L1.txt
```

Read each lecture's transcript **in full**. Skimming drops exactly the explanations that make these notes worth having.

## 3. Choose the slides to embed

```bash
bash scripts/slide_scan.sh "Lecture 1/deck.pdf"     # per page: chars, images, figures
python3 scripts/contact_sheet.py deck.pdf 8,11,13 sheet.png   # then LOOK at sheet.png
```

`slide_scan.sh` counts the images on each page and discounts the ones that belong to the slide template (the same logo on most pages), so its `figures` column and its suggested page list point at real diagram slides. It only sees raster images: a diagram drawn from vector shapes appears as a page with few characters and no images, so also render a contact sheet of the whole deck (`1-999`) and look for those.

Embed the diagram slides. Caption them from the rendered image, never from the page title alone. Zoom one page to ~110 dpi when a table or figure has to be reproduced exactly.

## 4. Write the notes

One chapter per lecture, following slide order, one `Ln.tex` per lecture plus a master file. Compile after each chapter so errors stay local.

Read `references/authoring.md` for what must survive from the transcript (examples, analogies, student questions, corrections, admin, quiz walkthroughs, exam hints), how the four box types are used, and how to caption embedded slides.

Copy `assets/preamble.tex` into the build directory and set the course name and two brand colours at the top. It defines `keybox`, `lecturer`, `exambox`, `adminbox`, `\slide`, `\slidesmall` and `\term`. `example/` holds a minimal master file, one chapter and a two-page placeholder deck to start from.

## 5. Build and deliver

```bash
pdflatex -interaction=nonstopmode notes.tex   # twice, for the ToC
```

Embedded slide pages make the PDF large. Shrink the **source decks** before the final build — `gs -dPDFSETTINGS=/ebook` took one build from 36 MB to 3 MB with no visible loss — rather than the finished document, and keep the originals.

## 6. Verify before handing over

Render the finished PDF at 40 dpi into contact sheets and **look at them**. Check: figures resolved (no "file not found" draft boxes), captions render, coloured boxes did not break badly across pages, tables fit the text width, chapter count matches, every chapter ends with a summary box. Then deliver the PDF and say which working folders were left behind.

`references/troubleshooting.md` has the failures worth knowing in advance: missing fonts, `\caption*`, oversized files, slow cloud-synced folders, and sandbox shells that kill background jobs.

## Scope note

Generated notes embed images of the original slides. That is normal for personal study; redistributing them is the user's call and their responsibility. Say so once if the notes are clearly headed for a public place, and otherwise do not editorialise.
