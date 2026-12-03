# Troubleshooting

## LaTeX

| Symptom | Cause and fix |
|---|---|
| `File 'lmodern.sty' not found` | Minimal TeX Live. Use `mathpazo` (the bundled preamble does) or install `texlive-fonts-recommended`. |
| `pdfTeX error (font expansion): auto expansion is only possible with scalable fonts` | `microtype` with a bitmap font, usually right after the error above. Load a scalable font package, or drop `microtype`. |
| Caption prints as `Figure 1.2: *` | `\caption*` needs the `caption` package. The preamble loads it with `labelformat=empty`. |
| `File 'L1.pdf' not found: using draft setting` | The deck is not in the build directory, or was moved mid-build. Figures silently become empty boxes, so always do the visual check in step 6. |
| Overfull `\hbox` on a display equation | Split it into an `align*`; a long single-line formula will run into the margin. |
| Table wider than the page | `tabularx` with `\linewidth` and one `X` column for the prose column. |
| Table of contents empty or stale | Run `pdflatex` twice. |

## Size

A build with ~70 embedded slide pages came out at 36 MB. Compressing the **source decks** first with
`gs -q -dNOPAUSE -dBATCH -sDEVICE=pdfwrite -dPDFSETTINGS=/ebook -sOutputFile=out.pdf in.pdf`
brought the finished PDF to 2.8 MB with no visible loss. Do this before the final build, not to the finished document, and keep the originals.

Many transfer paths cap at 20 MB per file; check before promising delivery.

## Working with files on someone else's machine

- Do the cheap work where the files are: `pdftotext`, `pdfinfo`, `pdfimages`, `ffmpeg`. Move only small text files.
- Cloud-synced folders (OneDrive, Dropbox, iCloud) are slow and erratic to read through an agent bridge. Expect timeouts, retry once, then reduce the file instead of retrying again.
- Write working files (extracted audio, slide text) into a clearly named temporary subfolder, and tell the user where it is at the end — an agent usually cannot delete files on their machine without a separate permission.

## Sandboxed shells

Some shells on a user's machine run in a VM that terminates every process when the call returns, and cap each call at ~45 seconds:

- background tricks (`nohup`, `setsid`, `tmux`, cron) do **not** survive;
- design every long job as "resume from what is already on disk", with a sentinel file per finished unit;
- keep intermediate files outside the shared folders so the user's directories stay clean, but remember anything outside them usually cannot be copied out.

## Transcript quality

- Smaller whisper models mishear technical vocabulary and proper nouns. Prefer `large-v3-turbo` when a GPU is available.
- Lectures with heavy accents, poor room mics, or lots of cross-talk need spot-checking against the slides for any figure you plan to state as fact.
- Non-English lectures: pass `-l <code>` to `whisper-cli`, and decide with the user whether notes should be in the lecture's language or translated.
