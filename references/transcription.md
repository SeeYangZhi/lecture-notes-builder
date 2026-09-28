# Transcription

Goal: one plain-text transcript per recording, in a `Transcripts/` folder beside the lecture folders, named after the video (`Lecture 3 (Group Project Intro).mp4` → `Lecture 3 (Group Project Intro).txt`).

## Preferred: whisper.cpp on the user's own machine

`scripts/transcribe_local.sh` builds whisper.cpp if needed, downloads `large-v3-turbo`, and transcribes every video under a folder, skipping ones already done.

```bash
bash scripts/transcribe_local.sh "/path/to/Course/Lectures"
```

Platform notes:

- **macOS (Apple silicon)** — the script builds with `-DGGML_METAL=1`. Roughly 5–15 minutes per hour of lecture on an M-series laptop. Needs `brew install cmake ffmpeg`.
- **Linux with an NVIDIA GPU** — build with `-DGGML_CUDA=1` (the script picks this up if `nvcc` is present). Needs `cmake`, `ffmpeg`, CUDA toolkit.
- **CPU only** — the same script works without a GPU flag but is far slower (roughly real-time to 3× real-time with `large-v3-turbo`). Drop to `base.en` or `small.en` if the audio is clear English and time matters more than accuracy.
- **Windows** — run the script under WSL2, or use the prebuilt whisper.cpp Windows binaries and mirror the same two commands (ffmpeg to 16 kHz mono WAV, then `whisper-cli -otxt`).

Keep the machine awake for long runs (`caffeinate -i <cmd>` on macOS, `systemd-inhibit` on Linux).

If you cannot run commands on that machine yourself, hand the user the script or the equivalent paste-ready prompt for whatever agent does have access to it, and wait for the `.txt` files to appear.

## Fallback: transcribing inside a short-lived sandbox shell

Some agent sandboxes give a shell on the user's machine that **kills every process when the call returns** and caps each call at ~45 seconds. `nohup`, `setsid`, `tmux` and cron all die with it. Transcription is still possible, but it has to be resumable and sliced:

1. Extract audio in ~30-minute slices with `ffmpeg -ss <start> -t 1800 -vn -ac 1 -ar 16000 -c:a libopus -b:a 24k`. Run 6–7 slices in parallel per call, and mark each finished file with a sentinel so re-runs skip it.
2. Split those into 10-minute WAV segments (`-f segment -segment_time 600 -c:a pcm_s16le`).
3. Build whisper.cpp there once. If `cmake` is unavailable, compiling the ggml + whisper + cli sources directly with `g++ -O3 -mcpu=native -pthread` works; keep object files in the home directory so the build resumes across calls.
4. Transcribe **one segment per call** with a small quantised model:
   `whisper-cli -m ggml-base.en-q5_1.bin -f seg.wav -t 4 -bo 1 -bs 1 -nt -np > out.tmp && mv out.tmp out.txt`
   The `.tmp`-then-`mv` makes an interrupted call retryable. About 17× real-time on four ARM cores, so a 10-minute segment fits in ~35 s.
5. Concatenate segments in filename order per lecture.

Accuracy with `base.en` is noticeably below `large-v3-turbo` on technical vocabulary; say so in the notes' front matter, and prefer the slides whenever the two disagree.

## Moving files between machines

Staging files from a cloud-synced folder (OneDrive, Dropbox, iCloud) into an agent workspace can be very slow and time out unpredictably — a 1 MB file may fail while 300 KB succeeds, and it varies minute to minute. So:

- extract slide text **where the files are** (`pdftotext -layout`) and move only the `.txt`;
- move slide PDFs one or two at a time, and shrink oversized ones with `gs -dPDFSETTINGS=/ebook` first;
- never move video files.
