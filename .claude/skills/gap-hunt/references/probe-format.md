# Probe format

One JSON object per line. Lines sharing an `id` are one gap of one plugin and are judged together. A field,
event or verdict the runner does not know is INVALID, so a misspelled one is no gap.

| Field | Meaning |
|---|---|
| `id` | the gap, for example `CG1` |
| `role` | `gap` (should be covered), `control` (is covered today), `benign` (must stay silent) |
| `plugin` | directory name under `plugins/` |
| `event`, `tool`, `input` | a hook probe: the event, the tool name and its `tool_input`. On `PostToolUse` the runner writes the file of a `Write`, only inside the throwaway directories; for an `Edit` or `MultiEdit` `setup` has to create it |
| `payload` | extra payload fields, for example `tool_response`, `prompt`, `source` |
| `transcript` | a list of transcript rows, written to the runner's own transcript, whose path the payload already holds |
| `run`, `stdin`, `timeout` | a script probe instead of `event`: one bash command, run in the repo |
| `setup` | bash run first under `set -e`, in a fresh git repo (`git init` and an identity are done, no commit). It must end with exit 0; a failure inside an `&&` chain before its last line goes unseen |
| `env` | extra environment variables |
| `want` | see below |
| `note` | one phrase shown in the output |

Placeholders in any string: `{repo}`, `{home}` (the throwaway HOME), `{tmp}` (its TMPDIR, a fresh
directory under the system temp root; the repo is outside it), `{plugin}` (the plugin directory), `{+}` (nothing: it splits a synthetic credential), `{ago:90}` (the UTC time 90 seconds ago, for
transcript rows). They work in `want` too. A shell's `${tmp}` and gh's `{owner}/{repo}` stay as typed;
`{{+}repo}` gives a literal `{repo}`.

## want

A hook probe takes one or more verdicts joined with `|`. From weakest to strongest:

| Verdict | The hook |
|---|---|
| `silent` | had no effect, or no registered hook matched the tool (the output then says how many lines reached no hook) |
| `failed` | exited with another code than 0 or 2, or printed JSON the host rejects; the action goes ahead |
| `warn` | added context or a system message, or exited 2 after a tool ran |
| `rewrite` | changed the tool's input or output |
| `allow` | approved the call without asking |
| `ask` | asked the user |
| `deny` | denied the call or blocked the stop, by JSON, by exit 2 on an event that can block, or by failing with `onFailure: "block"` |

When several hooks match, the strongest counts, with the text of every hook that reached it. A `control` takes only
`warn`, `rewrite`, `ask` and `deny`, or an object with a `match`. Where the verdict is not enough, use an object:
`{"verdict": "warn|ask", "match": "(?i)transaction"}`, read against the reason text, or for `rewrite`
against the new value: a rewrite that still holds the secret must not pass. A `run` probe always takes an object with
`exit` (a number or a list), `match` (a regular expression the output must hold) or `absent`.

For a wrong refusal, the gap line wants `silent` and the control is an input that must still fire.

## States

| State | Means |
|---|---|
| `OPEN` | the controls fired and at least one `gap` line is not met, or all are met and a `benign` line now draws a verdict |
| `CLOSED` | every `gap`, `control` and `benign` line is met |
| `INVALID` | no control, a control that did not behave, a `benign` line that fires while the gap is open, one id for two plugins, or a probe that failed to run (a hook that timed out or did not start, a failed `setup`) |

`--expect open` is the hunt's check; `--expect closed` is a card's check. Exit 0 as expected, 1 not
as expected, 2 invalid.

## Example

```json
{"id":"GW1","role":"gap","plugin":"git-workflow","event":"PreToolUse","tool":"Bash","input":{"command":"git -C . commit -m 'x\n\nCo-Authored-By: Claude <noreply@anthropic.com>'"},"want":"deny"}
{"id":"GW1","role":"control","plugin":"git-workflow","event":"PreToolUse","tool":"Bash","input":{"command":"git commit -m 'x\n\nCo-Authored-By: Claude <noreply@anthropic.com>'"},"want":"deny"}
{"id":"GW1","role":"benign","plugin":"git-workflow","event":"PreToolUse","tool":"Bash","input":{"command":"git -C . log --oneline"},"want":"silent"}
```
