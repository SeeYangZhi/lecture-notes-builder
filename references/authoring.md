# Authoring the notes

The test for every chapter: could someone who missed the lecture and never watches the recording sit the exam on this alone?

## Structure

One chapter per lecture, following the slide order, in its own `Ln.tex`. Inside a chapter:

- sections mirror the deck's own sections, not the individual slides;
- slide bullets are written out as full statements, not compressed into keywords;
- the lecturer's commentary is merged in next to the slide it belongs to;
- the chapter ends with a summary box.

A master `notes.tex` holds the title, a short "how to read these notes" paragraph, `\tableofcontents`, and `\input{L1.tex}` … Compile after each chapter.

## What must survive from the transcript

Slides are the skeleton; the transcript is most of the value. Keep:

- **worked examples and analogies**, including the silly ones — they are what makes a concept stick, and exam answers often reuse them;
- **student questions and the answers given**, marked as questions;
- **corrections** to the slides, and anything the lecturer narrated over a diagram that the slide does not say;
- **admin**: deadlines, weightings, submission rules, test format and what is allowed in it;
- **quiz and past-paper walkthroughs**, including why the wrong options are wrong;
- **explicit exam hints**, "this is the trade-off", and "students usually get this wrong";
- **numbers and named tools** mentioned aloud but absent from the slide.

Drop only: greetings, mic checks, room logistics, breaks, and repetition that adds nothing.

Do not summarise a lecturer's explanation into a single line because it sounds informal. Paraphrase for readability, keep the content and the example intact, and keep their terminology ("we call this X in this course").

## Accuracy

- Machine transcripts mishear names, acronyms and figures. Where speech and slides disagree, **the slides win**; say this once in the front matter.
- Recompute anything you can rather than repeating a misspoken figure (e.g. derive yearly downtime from an uptime percentage), and show the formula.
- Mark genuine uncertainty inline rather than inventing a plausible value.

## Boxes

| Box | Use for |
|---|---|
| `keybox` (blue) | definitions worth memorising, chapter summaries |
| `lecturer` (orange) | everything said aloud: explanations, examples, analogies, answers to questions |
| `exambox` (red) | exam hints, trade-offs, common mistakes, "how to answer this" |
| `adminbox` (grey) | deadlines, assessment structure, logistics, tour sign-ups |

Boxes are for material that is genuinely different in kind. A chapter that is 80% orange boxes has failed to integrate the transcript into the notes.

## Embedding slides

```latex
\slide{L1}{19}{Course roadmap: service models, deployment models, defining attributes...}
\slidesmall{L2}{7}{Service model pyramid: IaaS at the base, then PaaS, then SaaS.}
```

- `\slide` is 0.72 of the text width for dense diagrams, `\slidesmall` 0.55 for simple ones.
- The caption describes **what the figure shows**, so the notes still make sense if the image fails to render. Transcribe the labels that matter.
- Two related slides (before/after, type 1/type 2) go side by side in one `figure` with a combined caption.
- Do not embed text-only slides; those are written out as prose instead.
