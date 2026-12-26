# Brief and the four files `film.py` reads

## The brief

Fill in what the user gave. Ask for every other field before any work starts, one question a field
and up to four questions a call, and write the answers to `brief.txt`. The first option in a row is
the one to recommend. Under a typed `--run-to-end` take it and log the reason in `brief.txt`.

| Field | Blank: ask, with these options |
|---|---|
| Type | product demo (shows it working) / launch (sells one message) / explainer (teaches one idea); recommend the one closest to the ask |
| Product URL or topic | no options: there is no film without one |
| Who is watching, and what they do in the last second | two or three pairs read from the product; the last second shows the action chosen |
| Length and format | 20 s 16:9 (one layout, quickest to make) / 30 s 16:9 (room for a second point, half as long again to render) / 16:9 + 9:16 (fills a phone too, costs a second layout pass) |
| Frame rate | UI demo: 60 (smooth cursor and scrolling, twice the frames to render), then 30. Anything else: 30 (half the render time, fast moves look less smooth), then 60 |
| Brand: logo, colours, fonts | the product site's (matches what the viewer finds there) / a file or folder the user names (right when the site is out of date) |
| Facts source: URL or file | the product site (public, linkable) / a file the user names (holds figures the site does not publish); every on-screen line comes from it |
| Reference video: a local MP4 | none (no breakdown) / a file the user names (its cuts and pacing guide the storyboard, one more pass) |
| Music: a local audio file | synthesized in code (`film.py music`: free and on the beat, but some viewers reject synthesized scores) / a track the user supplies (a real score; its licence is theirs to hold, and the cuts follow its beats) |
| Sound | music + sfx (needs no key) / voice + music + sfx (can carry an argument; needs a TTS tool with its key in an environment variable, and may spend credits; without one, stop and say so) / silent (nothing to mix; the picture carries everything) |
| Renderer | HyperFrames (Apache-2.0; Node 22.19+; `npx hyperframes init` in the workspace) / Remotion (React components; a paid company licence for a for-profit organisation over 3 employees) / hand-rolled HTML (nothing to install, every helper written by hand) |
| Run mode | not asked: stop at every ⏸ unless `--run-to-end` was typed |

A third-party TTS, music or SFX service is integration code: verify its current API docs before
calling it (the ccm-code plugin's `api-docs-first` rule). Ask before every call that spends
credits, `--run-to-end` or not: name the service, what is sent and the cost as far as the service
states it. One question may cover a batch it lists (eight voice lines, say), nothing after it.

## `facts.json`

```json
{"facts": [{"id": "f1", "text": "Reporting in 15 minutes",
            "original": "Teams cut weekly reporting from 4 hours to 15 minutes.",
            "url": "https://example.com/customers"}]}
```

`original` is the source sentence verbatim; `text` is the on-screen phrasing. `film.py check`
fails a line with no `fact`, an unknown id, or a number its fact's `original` + `text` lacks.

## `timing.json`

```json
{"fps": 60, "duration_s": 20, "sound": "music",
 "formats": [{"name": "16x9", "width": 1920, "height": 1080, "file": "film-16x9.mp4"},
             {"name": "9x16", "width": 1080, "height": 1920, "file": "film-9x16.mp4"}],
 "music": {"source": "synth", "bpm": 120, "beat_times": [0.0, 0.5, 1.0]},
 "scenes": [{"id": "hook", "start": 0.0, "cut": "hard"}, {"id": "proof", "start": 4.0, "cut": "hard"}],
 "actions": [{"id": "click-export", "t": 6.5}],
 "text": [{"text": "Reporting in 15 minutes", "fact": "f1", "start": 0.2, "end": 2.0,
           "format": "16x9", "box": {"x": 160, "y": 420, "w": 900, "h": 140}}]}
```

`music` is written by `film.py music` or `film.py beats --write`; never type beat times by hand.
`sound: "silent"` turns the sync checks off. A `box` (pixels in that format) turns on the
bottom-8% and overlap checks for that line; a line without one is checked for facts and hold only.
Every component reads its times from here — a duration typed into a component is a second
source of truth.

## `style.json`

```json
{"colors": {"ink": "#101014", "paper": "#f4f1ea", "accent": "#1f4fe0"},
 "text_pairs": [["ink", "paper"], ["paper", "accent"]],
 "easing": {"in": "cubic-bezier(0.22, 1, 0.36, 1)", "out": "cubic-bezier(0.4, 0, 1, 1)"},
 "handoffs": {"hook→proof": {"x": 960, "y": 540}}}
```

`text_pairs` lists every foreground/background pair text is set in; `check` computes each ratio.
More than six colours fails the style lock.

## `ledger.txt`

`film.py check --ledger ledger.txt --round N` appends one block per round. Add the review round's
severity counts and the loudness before/after line by hand, so every round shows before and
after numbers.
