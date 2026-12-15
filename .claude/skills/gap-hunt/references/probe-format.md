# Probe format

One JSON object per line. Lines sharing an `id` are one gap and are judged together.

| Field | Meaning |
|---|---|
| `id` | the gap, for example `CG1` |
| `role` | `gap` (should be covered), `control` (is covered today), `benign` (must stay silent) |
| `plugin` | directory name under `plugins/` |
| `event`, `tool`, `input` | a hook probe: the event, the tool name and its `tool_input` |
| `payload` | extra payload fields, for example `tool_response`, `prompt`, `source`, `transcript_path` |
| `transcript` | a list of transcript rows, written to the file `transcript_path` names |
| `run`, `stdin`, `timeout` | a script probe instead of `event`: one bash command, run in the repo |
| `setup` | bash run first, in a fresh git repo (`git init` and an identity are done, no commit) |
| `env` | extra environment variables |
| `want` | see below |
| `note` | one phrase shown in the output |

Placeholders in any string: `{repo}`, `{home}` (the throwaway HOME), `{tmp}` (its TMPDIR, a fresh
directory under the system temp root; the repo is outside it), `{plugin}` (the plugin directory), `{+}` (nothing: it splits a synthetic credential), `{ago:90}` (the UTC time 90 seconds ago, for
transcript rows).

## want

A hook probe takes one or more verdicts joined with `|`. From weakest to strongest:

| Verdict | The hook |
|---|---|
| `silent` | had no effect, or no registered hook matched the tool |
| `warn` | added context or a system message |
| `rewrite` | changed the tool's input or output |
| `ask` | asked the user |
| `deny` | denied the call, blocked the stop, or exited 2 |

When several hooks match, the strongest counts. Where the verdict is not enough, use an object:
`{"verdict": "warn|ask", "match": "(?i)transaction"}`, read against the reason text, or for `rewrite`
against the new value: a rewrite that still holds the secret must not pass. A `run` probe always takes an object with
`exit` (a number or a list), `match` (a regular expression the output must hold) or `absent`.

For a wrong refusal, the gap line wants `silent` and the control is an input that must still fire.

## States

| State | Means |
|---|---|
| `OPEN` | the controls fired and at least one `gap` line is not met, or all are met and a `benign` line now draws a verdict |
| `CLOSED` | every `gap`, `control` and `benign` line is met |
| `INVALID` | no control, a control that did not behave, a `benign` line that fires while the gap is open, or a probe that failed to run |

`--expect open` is the hunt's check; `--expect closed` is a card's check. Exit 0 as expected, 1 not
as expected, 2 invalid.

## Example

```json
{"id":"CG1","role":"gap","plugin":"command-guard","event":"PreToolUse","tool":"Bash","input":{"command":"kubectl -n prod delete pvc data-0"},"want":"deny"}
{"id":"CG1","role":"control","plugin":"command-guard","event":"PreToolUse","tool":"Bash","input":{"command":"kubectl delete pvc data-0 -n prod"},"want":"deny"}
{"id":"CG1","role":"benign","plugin":"command-guard","event":"PreToolUse","tool":"Bash","input":{"command":"kubectl -n prod get pods"},"want":"silent"}
```
