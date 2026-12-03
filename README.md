# lecture-notes-builder

Two [Claude skills](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) and a command-line tool for turning lecture recordings and slide decks into study material:

| | What it does |
|---|---|
| **`lecture-transcriber`** skill | Transcribes a video, or a whole folder of lecture recordings, to text with whisper.cpp on your own machine. |
| **`lecture-notes-builder`** skill | Merges slide decks with those transcripts into one LaTeX PDF of detailed notes — every slide written out, everything the lecturer said merged in beside it, and diagram slides embedded as figures. |
| **`transcribe`** command | The transcriber's script, usable directly from a terminal. |

The notes builder was written for the case where you have the materials but did not attend: the target is notes you can revise from without watching the recordings.

## Install

```bash
git clone https://github.com/SeeYangZhi/lecture-notes-builder.git
cd lecture-notes-builder
./install.sh
```

`install.sh` links both skills into `~/.claude/skills` and links `transcribe` into `~/.local/bin`. They are links, so `git pull` updates everything; `./install.sh --uninstall` removes them. Set `SKILLS_DIR` or `BIN_DIR` first if your folders differ.

Then ask for what you want — "transcribe the recordings in ~/Courses/CS5224/Lectures", or "make detailed notes from the slides and recordings in ~/Courses/CS5224" — and the matching skill triggers.

## The `transcribe` command

```bash
transcribe "Lecture 3/Lecture 3.mp4"        # -> "Lecture 3/Lecture 3 - transcript.txt"
transcribe lecture.mp4 -o notes/lecture.txt
transcribe ~/Courses/CS5224/Lectures        # every video under it -> Lectures/Transcripts/<name>.txt
```

Folder runs are resumable: a video whose transcript exists is skipped. Options: `-m base.en` for a faster model, `-l zh` or `-l auto` for other languages, `--no-vad`, `--force`, and `--setup` to build whisper.cpp and download the models without transcribing. `transcribe --help` lists them.

The first run builds whisper.cpp in `~/whisper.cpp` and downloads the `large-v3-turbo` model (about 1.5 GB): Metal on Apple silicon, CUDA if `nvcc` is present, otherwise CPU. Nothing is uploaded to a transcription service.

Whisper sometimes repeats a line many times over silence. `skills/lecture-transcriber/scripts/clean_transcript.py transcript.txt` removes the repeats.

## What the notes builder produces

- One chapter per lecture, following the slide order.
- Slide bullets written out as full statements, not keywords.
- The lecturer's spoken explanations, examples, analogies, answers to student questions, corrections, and admin details, merged in next to the relevant slide.
- Diagram slides embedded as captioned figures.
- Colour-coded boxes: key points (blue), lecturer's explanation (orange), exam hints and trade-offs (red), admin (grey), plus a summary box per chapter.

A first run over six 90-minute lectures produced a 96-page PDF.

## Requirements

| Need | For |
|---|---|
| ffmpeg + cmake | transcribing |
| poppler (`pdftotext`, `pdfimages`, `pdftoppm`, `pdfinfo`) | reading and rendering slides |
| TeX Live with `tcolorbox`, `titlesec`, `tabularx`, `caption`, `microtype` | building the PDF |
| Pillow (`pip install pillow`) | contact sheets |
| ghostscript | shrinking the source decks before the final build |

On macOS: `brew install ffmpeg cmake poppler ghostscript`, plus a TeX distribution such as MacTeX.

## Layout

```
install.sh                                links the skills and the transcribe command
skills/lecture-transcriber/
  SKILL.md                                the transcription workflow
  scripts/transcribe.sh                   the transcribe command (whisper.cpp build + run)
  scripts/clean_transcript.py             remove whisper's repeated lines
  references/transcription.md             platform notes; sandbox fallback
skills/lecture-notes-builder/
  SKILL.md                                the notes workflow
  assets/preamble.tex                     document class, boxes, \slide macro
  scripts/slide_scan.sh                   per-page text/image counts; suggests figure pages
  scripts/contact_sheet.py                render selected pages into one image to look at
  scripts/reflow_transcript.py            join whisper's short lines into paragraphs
  references/authoring.md                 what must survive from the transcript; box usage
  references/troubleshooting.md           LaTeX, size, cloud-folder and sandbox failures
  example/                                minimal notes.tex, one chapter, a placeholder deck
```

## Per course

Set the course name and the two brand colours in the `PER COURSE` block of `assets/preamble.tex`.

## Status

The notes workflow comes from one full run (six lectures, about nine hours of audio) and was cleaned up for reuse. What has been checked since:

- `transcribe`, `clean_transcript.py`, `slide_scan.sh`, `contact_sheet.py` and `reflow_transcript.py` were run on macOS (Apple silicon, the system bash 3.2) against short test recordings and a real 31-page deck.
- The LaTeX preamble and `example/` have not been recompiled since the reorganisation into two skills.
- Nothing here has been run on Linux or Windows, and the notes workflow has not been exercised end to end on a second course. Expect rough edges with different folder layouts, `.pptx` decks, and non-English lectures.

Issues and PRs welcome.

## Note on the output

The notes embed images of the original slides and paraphrase the lecturer. That is ordinary personal study use. Anything beyond that — publishing the generated notes, sharing them outside your cohort — is your call and your responsibility, and depends on your institution's rules and local copyright law.

## Licence

MIT, see [LICENSE](LICENSE). The licence covers these skills and scripts, not the notes or transcripts they generate.
