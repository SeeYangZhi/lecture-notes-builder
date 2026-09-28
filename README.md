# lecture-notes-builder

A [Claude skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) that turns a folder of lecture slide decks and recordings into a single LaTeX PDF of detailed notes — every slide written out, everything the lecturer said merged in beside it, and diagram slides embedded as figures.

It was written for the case where you have the materials but did not attend: the target is notes you can revise from without watching the recordings.

## What it produces

- One chapter per lecture, following the slide order.
- Slide bullets written out as full statements, not keywords.
- The lecturer's spoken explanations, examples, analogies, answers to student questions, corrections, and admin details, merged in next to the relevant slide.
- Diagram slides embedded as captioned figures.
- Colour-coded boxes: key points (blue), lecturer's explanation (orange), exam hints and trade-offs (red), admin (grey), plus a summary box per chapter.

A first run over six 90-minute lectures produced a 96-page PDF.

## Install

Clone into your skills directory:

```bash
git clone https://github.com/<you>/lecture-notes-builder.git ~/.claude/skills/lecture-notes-builder
```

Then ask for notes from a course folder — "make detailed notes from the slides and recordings in ~/Courses/CS5224" — and the skill triggers.

## Requirements

| Need | For |
|---|---|
| poppler-utils (`pdftotext`, `pdfimages`, `pdftoppm`, `pdfinfo`) | reading and rendering slides |
| TeX Live with `tcolorbox`, `titlesec`, `tabularx`, `caption`, `microtype` | building the PDF |
| ghostscript | shrinking the finished PDF |
| ffmpeg + cmake | transcribing, if you don't already have transcripts |
| Pillow | contact sheets (`pip install pillow`) |

Transcription runs whisper.cpp locally: Metal on Apple silicon, CUDA if `nvcc` is present, otherwise CPU. Nothing is uploaded to a transcription service.

## Layout

```
SKILL.md                      the workflow
assets/preamble.tex           document class, boxes, \slide macro
scripts/transcribe_local.sh   whisper.cpp build + transcribe loop (resumable)
scripts/slide_scan.sh         per-page text/image counts; suggests figure pages
scripts/contact_sheet.py      render selected pages into one image to look at
scripts/reflow_transcript.py  join whisper's short lines into paragraphs
references/transcription.md   platform notes; sandbox fallback; moving files
references/authoring.md       what must survive from the transcript; box usage
references/troubleshooting.md LaTeX, size, cloud-folder and sandbox failures
example/                      minimal notes.tex + chapter skeleton
```

## Per course

Set the course name and the two brand colours in the `PER COURSE` block of `assets/preamble.tex`.

## Status

Built from one full run (six lectures, ~9 hours of audio) and cleaned up for reuse. The scripts and the preamble are tested; the workflow has not yet been exercised end-to-end on a second course, so expect rough edges with different folder layouts, `.pptx` decks, and non-English lectures. Issues and PRs welcome.

## Note on the output

The notes embed images of the original slides and paraphrase the lecturer. That is ordinary personal study use. Anything beyond that — publishing the generated notes, sharing them outside your cohort — is your call and your responsibility, and depends on your institution's rules and local copyright law.

## Licence

MIT, see [LICENSE](LICENSE). The licence covers this skill, not the notes it generates.
