# Four roles — the main session builds, fresh subagents do the rest

The builder never judges its own work. Dispatch each role with the Agent tool as a general-purpose
subagent at the effort named; it does not load this skill, so paste the contract below into its
prompt, with `<plugin>` replaced by this plugin's root (where SKILL.md's commands point). Its isolation is instructed, not enforced — nothing stops a reviewer opening another
file — so the instruction is stated plainly and the return is checked for it. Standing:
agent-graded.

Add this line to every prompt: "A gap, contradiction or choice the user would notice is not yours:
leave that part undone and return it under `QUESTIONS`, with the options and what each costs." Put
what comes back to the user before the next step; only under a typed `--run-to-end` settle it
yourself and log why.

## 1. Breakdown — effort medium, only with a reference video

Prompt: "Reference video: `<path>`. Run
`python3 "<plugin>/parts/design-kit/scripts/film.py" cuts <path>` for its cuts and shot lengths, then
`film.py sheet <path> --out <ws>/.frames/ref --every 0.1` and Read the sheets covering each cut
(each sheet's `index.json` entry lists the exact time of every tile, row by row).
Return: shot lengths (median and range), shot types, transitions, how type enters and leaves,
pacing per section, and what happens on the beat. Learn the patterns; copy no footage or music."

## 2. Storyboard — effort medium

Prompt: "Brief: `<brief.txt>`. Facts: `<facts.json>`. Beat grid: `<timing.json music>`.
Return three directions that differ in structure, not palette. For each, one table: time, picture,
what the viewer should learn, sound, how it hands off to the next shot. Hard cuts land on beats. A
muted viewer must follow it. Use only lines `facts.json` supports; mark each with its fact id.
Where the brief or the facts are silent, return the question; do not fill it in."

The main session shows the three and asks which to build ⏸ (under a typed `--run-to-end` it picks
the strongest and logs why).

## 3. Build — the main session, effort high

Once `timing.json` exists: write `style.json` first, render three still frames from it to lock the
style ⏸, then one component per scene. Read every time from `timing.json`, compute every value
from the frame number, seed every random.

## 4. Review — effort high, a new subagent every round

Prompt: "You review one rendered film. Read only these: `<mp4>`, `<facts.json>`[, the reference
contact sheets]. Open no other file. Run
`python3 "<plugin>/parts/design-kit/scripts/film.py" sheet <mp4> --out <ws>/.frames/review-<n> --every 0.2 --per 20`
and Read every sheet. Every on-screen line must come from facts.json. List problems by severity
(blocker / should-fix / polish) with timecodes from the tile times in the sheet index. Earlier rounds found:
`<list>` — recheck each and say fixed or not. End with exactly `ship` or `another pass`."

The main session checks each finding against its frame and fixes the ones that hold, worst first. A
fix that changes the storyboard, the style or a line the user approved is asked first. A finding
that does not hold goes into `ledger.txt` with the reason; the next round goes to another new
reviewer. Before delivery show the user those rejected findings and ask which to fix after all.
Five rounds at most; still failing → list what is left and ask: more rounds, deliver as it is, or
stop. Under a typed `--run-to-end` the delivery message lists both instead of asking.

## Muted test — before delivery, effort medium

Prompt: "You watch one film with the sound off. Run
`python3 "<plugin>/parts/design-kit/scripts/film.py" sheet <mp4> --out <ws>/.frames/muted --every 0.5` and Read
every sheet; open no other file. Return one line per 2 s of what happens on screen, then the
film's point in one sentence."

Compare its retelling with the storyboard's "what the viewer should learn" column; a beat it
missed is a picture problem, not a copy one.
