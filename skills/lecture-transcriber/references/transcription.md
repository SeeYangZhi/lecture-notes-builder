# Transcription: platforms, fallbacks and moving files

Goal: one plain-text transcript per recording. For a course, that means a `Transcripts/` folder beside the lecture folders, each file named after its video (`Lecture 3 (Group Project Intro).mp4` → `Lecture 3 (Group Project Intro).txt`). A folder run of `scripts/transcribe.sh` produces exactly that.

## Platform notes

- **macOS (Apple silicon)** — the script builds with `-DGGML_METAL=1`. Roughly 5–15 minutes per hour of lecture on an M-series laptop. Needs `brew install cmake ffmpeg`. The script runs under the bash 3.2 that macOS ships.
- **Linux with an NVIDIA GPU** — built with `-DGGML_CUDA=1` when `nvcc` is present. Needs `cmake`, `ffmpeg` and the CUDA toolkit.
- **CPU only** — the same script works without a GPU flag but is far slower (roughly real-time to 3× real-time with `large-v3-turbo`). Use `-m base.en` or `-m small.en` if the audio is clear English and time matters more than accuracy.
- **Windows** — run the script under WSL2, or use the prebuilt whisper.cpp Windows binaries and mirror the same two commands (ffmpeg to 16 kHz mono WAV, then `whisper-cli -otxt`).

Set `WHISPER_DIR` if whisper.cpp lives somewhere other than `~/whisper.cpp`.

Voice-activity detection is on by default and uses the `silero-v5.1.2` model, which the script downloads. It skips long silences, which is faster and cuts down on whisper repeating itself. If the model cannot be downloaded the script carries on without it.

## If you cannot run commands on the machine that holds the videos

Hand the user the script, or a paste-ready prompt for whatever agent does have access to that machine, and wait for the `.txt` files to appear:

```
Transcribe my lectures with the lecture-transcriber skill:
caffeinate -i bash <skill>/scripts/transcribe.sh "<course folder>/Lectures"
```

## Fallback: a short-lived sandbox shell

Some agent sandboxes give a shell on the user's machine that **kills every process when the call returns** and caps each call at about 45 seconds. `nohup`, `setsid`, `tmux` and cron all die with it, so `transcribe.sh` cannot finish there. Transcription is still possible, but it has to be sliced and resumable:

1. Extract audio in ~30-minute slices with `ffmpeg -ss <start> -t 1800 -vn -ac 1 -ar 16000 -c:a libopus -b:a 24k`. Run 6–7 slices in parallel per call, and mark each finished file with a sentinel so re-runs skip it.
2. Split those into 10-minute WAV segments (`-f segment -segment_time 600 -c:a pcm_s16le`).
3. Build whisper.cpp there once. If `cmake` is unavailable, compiling the ggml + whisper + cli sources directly with `g++ -O3 -mcpu=native -pthread` works; keep object files in the home directory so the build resumes across calls.
4. Transcribe **one segment per call** with a small quantised model:
   `whisper-cli -m ggml-base.en-q5_1.bin -f seg.wav -t 4 -bo 1 -bs 1 -nt -np > out.tmp && mv out.tmp out.txt`
   The `.tmp`-then-`mv` makes an interrupted call retryable. About 17× real-time on four ARM cores, so a 10-minute segment fits in about 35 seconds.
5. Concatenate segments in filename order per lecture.

Accuracy with `base.en` is noticeably below `large-v3-turbo` on technical vocabulary; say so wherever the transcript is used.

## Moving files between machines

Staging files from a cloud-synced folder (OneDrive, Dropbox, iCloud) into an agent workspace can be very slow and time out unpredictably — a 1 MB file may fail while 300 KB succeeds, and it varies minute to minute. So:

- transcribe **where the videos are** and move only the `.txt` files;
- never move video files.
