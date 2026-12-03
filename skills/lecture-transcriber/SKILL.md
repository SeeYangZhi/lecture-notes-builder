---
name: lecture-transcriber
description: Transcribe lecture or meeting videos (MP4, MKV, MOV and similar) to text with whisper.cpp running locally on the user's machine. Use when the user wants a transcript of a recording, wants to know what was said in a video, asks to convert a video or a folder of lecture recordings to text, or mentions whisper / whisper.cpp for transcription.
---

# Lecture Transcriber

Turn a video, or a whole folder of lecture recordings, into plain-text transcripts with whisper.cpp. Everything runs on the user's own computer; nothing is uploaded.

## 1. Transcribe

`scripts/transcribe.sh` does the whole job: it builds whisper.cpp and downloads the model on first use, extracts 16 kHz mono audio with ffmpeg, runs `whisper-cli`, and cleans up.

```bash
# one video -> "<video name> - transcript.txt" beside it
bash scripts/transcribe.sh "/path/Lecture 3/Lecture 3.mp4"

# one video, chosen output path
bash scripts/transcribe.sh lecture.mp4 -o notes/lecture.txt

# every video under a folder -> "<folder>/Transcripts/<video name>.txt"
bash scripts/transcribe.sh "/path/Course/Lectures"
```

Folder runs are resumable: a video whose transcript already exists is skipped, so re-running after an interruption picks up where it stopped. `--force` redoes them.

| Option | Use |
|---|---|
| `-m base.en` | a smaller, faster model when the audio is clear English and time matters more than accuracy (default `large-v3-turbo`) |
| `-l zh`, `-l auto` | non-English lectures; the default is `en` |
| `--no-vad` | turn off voice-activity detection, which otherwise skips long silences |
| `--setup` | build and download only, then exit — useful to get the slow part done first |

The first run needs `ffmpeg` and `cmake` (`brew install ffmpeg cmake`, or `apt install ffmpeg cmake`) and takes 5–10 minutes to build, plus a 1.5 GB model download. Tell the user this before starting so the wait is expected.

**Time:** roughly 5–15 minutes per hour of lecture on Apple silicon with Metal; far slower on CPU only. For long runs keep the machine awake: `caffeinate -i bash scripts/transcribe.sh …` on macOS, `systemd-inhibit` on Linux. A two-hour video simply takes a while; it has not hung.

If the shell you have is a short-lived sandbox that kills processes when a call returns, or you cannot run commands on the machine that holds the videos, read `references/transcription.md` for the sliced fallback and the hand-off route.

## 2. Clean up

Whisper sometimes repeats the last line many times over silence or applause. If the transcript shows that, remove the repeats:

```bash
python3 scripts/clean_transcript.py "Lecture 3 - transcript.txt"   # -> "… - transcript.clean.txt"
```

## 3. Deliver

Say where each transcript was written and give a one-line description: the subject, the approximate length, and any quality problem worth knowing about (heavy background noise, cross-talk, a stretch of garbled technical terms).

## Limits to state when relevant

- **Who said what:** whisper.cpp does not separate speakers. `-tdrz` is experimental and needs a special model; do not promise it.
- **Technical vocabulary and names:** even `large-v3-turbo` mishears acronyms, names and figures, more so with poor microphones or strong accents. A transcript is a draft of what was said, not a record.
- **If the transcripts are for lecture notes:** the `lecture-notes-builder` skill takes over from here; it expects the `Transcripts/` folder a folder run produces.
