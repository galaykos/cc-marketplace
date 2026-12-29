#!/usr/bin/env bash
# Harness for plan-overlap.sh. Load-bearing: the same group is clean with disjoint files and red once one
# path is shared, so the clean verdict is not vacuous; a dependency or an unlisted file set also refuses it.
set -u
here=$(cd "$(dirname "$0")" && pwd)
C="$here/../plan-overlap.sh"
[ -x "$C" ] || { printf 'FAIL: plan-overlap.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

card() { # <id> <depends-on> <file element>...
  local id=$1 deps=$2; shift 2
  {
    printf '<card id="%s">\n<depends-on>%s</depends-on>\n<facts>\n' "$id" "$deps"
    printf '%s\n' "$@"
    printf '</facts>\n<must-not>\n<file path="src/forbidden.ts" reason="another card owns it"/>\n</must-not>\n</card>\n'
  } > "$T/$id-card.md"
}
expect() { # name rc grep absent-grep -- args...
  local name=$1 want=$2 has=$3 lacks=$4; shift 5
  out=$(bash "$C" --dir "$T" "$@" 2>&1); rc=$?
  if [ "$rc" = "$want" ] && { [ -z "$has" ] || printf '%s' "$out" | grep -q -- "$has"; } \
     && { [ -z "$lacks" ] || ! printf '%s' "$out" | grep -q -- "$lacks"; }; then ok "$name"; else bad "$name (rc=$rc out=$out)"; fi
}
reset() { rm -f "$T"/*.md; }

card 01 none '<file path="src/a.ts" line="3" mode="edit">x</file>'
card 02 none '<file path="src/b.ts" mode="create"/>'
card 03 none '<file path="./src/c.ts" line="9" mode="edit">x</file>'
card 04 '01, 02' '<file path="src/a.ts" line="7" mode="edit">x</file>'
printf '# Index\n' > "$T/00-INDEX.md"
expect "levels follow <depends-on>" 0 "level 0: 01 02 03" "" --
expect "a dependent card sits one level down" 0 "level 1: 04" "" --
expect "a path shared across levels is not an overlap" 0 "" "overlap:" --
expect "a disjoint group is clean" 0 "" "." -- --group 01,02,03
expect "a forbidden file every card names is not a written file" 0 "" "forbidden" -- --group 01,02

card 03 none '<file path="src/a.ts" line="9" mode="edit">x</file>'
expect "the same group with one shared path is refused" 1 "overlap: cards 01 and 03 both write src/a.ts" "" -- --group 01,02,03
expect "the plan lists the same-level overlap and still exits 0" 0 "overlap: cards 01 and 03 both write src/a.ts" "" --
expect "a leading ./ and leading zeros do not hide it" 1 "overlap: cards 01 and 03" "" -- --group 1,3

card 03 none '<file path="./src/a.ts" line="9" mode="edit">x</file>'
expect "./src/a.ts is src/a.ts" 1 "both write src/a.ts" "" -- --group 01,03

card 03 none '<file path="src/" mode="create"/>'
expect "a directory entry covers the files under it" 1 "overlap: cards 01 and 03 both write src/a.ts" "" -- --group 01,03
card 03 none '<file path="src/ab.ts" mode="create"/>'
expect "a path that only starts with the same letters is disjoint" 0 "" "." -- --group 01,03

expect "a group holding a card and its dependency is refused" 1 "dependent: card 04 depends on card 02" "" -- --group 02,04
card 05 04 '<file path="src/e.ts" mode="create"/>'
expect "a dependency through another card counts" 1 "dependent: card 05 depends on card 02" "" -- --group 02,05

printf '**Files:** src/z.ts\n**Verify:** true\n' > "$T/06-legacy.md"
expect "a card with no moded <file> cannot be proven disjoint" 1 "no-files: card 06" "" -- --group 02,06
expect "the plan names it too" 0 "no-files: card 06" "" --

expect "a group naming a missing card is a usage error" 3 "no card 09" "" -- --group 01,09
expect "a one-card group is a usage error" 3 "at least two" "" -- --group 01
expect "a non-numeric group is a usage error" 3 "card numbers" "" -- --group 01,x

# A <depends-on> list may wrap over lines, a form ccm-work's card-set-lint accepts; read as none, it would plan a consumer beside its producer.
reset
card 01 none '<file path="src/a.ts" mode="create"/>'
card 02 $'\n  01\n' '<file path="src/b.ts" mode="create"/>'
expect "a <depends-on> list wrapped over lines is read" 0 "level 1: 02" "level 0: 01 02" --
expect "a group of a card and its wrapped dependency is refused" 1 "dependent: card 02 depends on card 01" "" -- --group 01,02

reset
card 01 02 '<file path="a" mode="create"/>'
card 02 01 '<file path="b" mode="create"/>'
expect "a dependency cycle is exit 3, not a plan" 3 "cycle" "level" --

reset
expect "an empty directory is a usage error" 3 "no cards" "" --

# --index: milestones of a 00-INDEX.md
reset
card 01 none '<file path="src/a/x.ts" mode="create"/>'
card 02 none '<file path="src/b/y.ts" mode="create"/>'
card 03 01 '<file path="src/c/z.ts" mode="create"/>'
card 04 none '<file path="README.md" line="1" mode="edit">x</file>'
index() { # <Files of A> <Files of B>
  cat > "$T/00-INDEX.md" <<EOT
# Index

Files: not/a/milestone.ts

## Milestones

### Milestone A — first
Files: $1
Cards: 01

### Milestone B — second
Files: $2
Cards: 02

### Milestone C — third
Files: src/c/z.ts:12 (current: inline), ./src/c/w.ts
Cards: 03

### Milestone D — close-out
Files: src/d/, README.md
Cards: 04

### Milestone E — unlisted
Cards: 04

## Notes
Files: src/a/
EOT
}
ix() { local name=$1 want=$2 has=$3 lacks=$4; expect "$name" "$want" "$has" "$lacks" -- --index "$T/00-INDEX.md"; }
index 'src/a/' 'src/b/y.ts'
ix "disjoint milestones are eligible" 0 "milestone A: eligible" ""
ix "the last path on a Files line is read" 0 "milestone B: eligible" ""
ix "a :line suffix, an annotation and ./ are stripped" 0 "milestone C: eligible" ""
ix "a milestone touching a shared file is serial" 0 "milestone D: serial — shared file README.md" ""
ix "a milestone with no Files line is serial" 0 "milestone E: serial — no Files: line" ""
ix "a card dependency across milestones is an order line" 0 "after: C needs A merged first" ""
ix "an unrelated pair has no order line" 0 "" "after: B"
ix "a Files line outside any milestone is ignored" 0 "" "milestone A: serial"
index 'src/a/' 'src/a/x.ts'
ix "the same milestone overlapping another's directory is serial" 0 "milestone A: serial — overlaps B on src/a/x.ts" ""
ix "and so is the other side" 0 "milestone B: serial — overlaps A on src/a/x.ts" ""
index 'src/a/x.ts:3' 'src/a/x.ts:90'
ix "two line numbers in one file overlap" 0 "milestone B: serial — overlaps A on src/a/x.ts" ""
index 'scripts/x.sh' 'pkg/yarn.lock'
ix "scripts/ and a lock file are shared files" 0 "milestone A: serial — shared file scripts/x.sh" ""
ix "a nested lock file too" 0 "milestone B: serial — shared file pkg/yarn.lock" ""
printf '<card id="05">\n<depends-on>none</depends-on>\n<agent>asset</agent>\n<facts>\n<file path="art/hero.glb" mode="create"/>\n</facts>\n</card>\n' > "$T/05-card.md"
printf '<card id="06">\n<depends-on>none</depends-on>\n<agent>generic</agent>\n<change>Call mcp__meshy__text_to_3d, save art/rock.glb</change>\n</card>\n' > "$T/06-card.md"
printf '# 07 — legacy\n\n**Agent:** asset\n' > "$T/07-legacy.md"
cat > "$T/00-INDEX.md" <<'EOT'
### Milestone F — model
Files: art/hero.glb
Cards: 05

### Milestone G — prop
Files: art/rock.glb
Cards: 06

### Milestone H — legacy
Files: art/tree.glb
Cards: 07

### Milestone I — code
Files: src/b/y.ts
Cards: 02
EOT
ix "a milestone holding a card tagged asset is serial" 0 "milestone F: serial — card 05 is tagged asset" ""
ix "a card naming an MCP tool makes its milestone serial" 0 "milestone G: serial — card 06 names mcp__meshy__text_to_3d" ""
ix "a legacy bold-label asset card does too" 0 "milestone H: serial — card 07 is tagged asset" ""
ix "a milestone with no such card stays eligible" 0 "milestone I: eligible" ""
printf '<card id="05">\n<depends-on>none</depends-on>\n<agent>generic</agent>\n<facts>\n<file path="art/hero.glb" mode="create"/>\n</facts>\n</card>\n' > "$T/05-card.md"
ix "the same milestone with another tag is eligible" 0 "milestone F: eligible" ""
printf '# Index\n\nno milestones here\n' > "$T/00-INDEX.md"
ix "an index with no milestone heading is a usage error" 3 "no \"### Milestone" ""
expect "--index with --group is a usage error" 3 "usage" "" -- --index "$T/00-INDEX.md" --group 01,02

# Which <depends-on> is the card's own: the first that opens a line outside <must-not> and a code fence, as card-set-lint.sh reads it.
reset
card 01 02 '<file path="src/a.ts" mode="create"/>'
card 02 none '<file path="src/b.ts" mode="create"/>'
{ printf '# 02\n\nThe old card used <depends-on>01</depends-on> here.\n\n'; cat "$T/02-card.md"; } > "$T/x" && mv "$T/x" "$T/02-card.md"
expect "a <depends-on> inside prose is not the card's (no cycle)" 0 "level 1: 01" "cycle" --
sed '/^The old card used/d' "$T/02-card.md" > "$T/x" && mv "$T/x" "$T/02-card.md"
awk '{ print } /^<card / { print "<must-not>"; print "<depends-on reason=\"x\">01</depends-on>"; print "<depends-on>01</depends-on>"; print "</must-not>" }' "$T/02-card.md" > "$T/x" && mv "$T/x" "$T/02-card.md"
expect "a <depends-on> inside <must-not>, before the card's own, is not the card's (no cycle)" 0 "level 1: 01" "cycle" --
sed '/^<must-not>$/,/^<\/must-not>$/d' "$T/02-card.md" > "$T/x" && mv "$T/x" "$T/02-card.md"
awk '{ print } /^<card / { print "~~~"; print "<depends-on>01</depends-on>"; print "~~~" }' "$T/02-card.md" > "$T/x" && mv "$T/x" "$T/02-card.md"
expect "a <depends-on> inside a ~~~ fence is not the card's (no cycle)" 0 "level 1: 01" "cycle" --
sed '/^~~~$/,/^~~~$/d' "$T/02-card.md" > "$T/x" && mv "$T/x" "$T/02-card.md"
printf '<depends-on>01</depends-on>\n' >> "$T/02-card.md"
expect "only the first element is read" 0 "level 1: 01" "cycle" --
# A fence closes on its own mark (cc_card_depends). fence <name> <printf text between <card> and the card's own <depends-on>>: card 02 depends on 01, not on the example's 03.
fence() {
  reset; card 01 none '<file path="src/a.ts" mode="create"/>'; card 03 none '<file path="src/c.ts" mode="create"/>'
  { printf '<card id="02">\n'; printf "$2"; printf '<depends-on>01</depends-on>\n<facts>\n<file path="src/b.ts" mode="create"/>\n</facts>\n</card>\n'; } > "$T/02-card.md"
  expect "$1" 1 "dependent: card 02 depends on card 01" "" -- --group 01,02
  expect "$1: not the example's" 0 "" "." -- --group 02,03
}
EX='<depends-on>03</depends-on>\n'
fence "a ~~~ line inside a backtick fence does not close it" "\140\140\140\n~~~\n$EX\140\140\140\n"
fence "a backtick line inside a ~~~ fence does not close it" "~~~\n\140\140\140\n$EX~~~\n"
fence "a backtick fence inside a ~~~ fence" "~~~md\n\140\140\140xml\n$EX\140\140\140\n~~~\n"
fence "a three-backtick fence inside a four-backtick one" "\140\140\140\140md\n\140\140\140xml\n$EX\140\140\140\n\140\140\140\140\n"
fence "a fence closed by a longer one" "\140\140\140\n$EX\140\140\140\140\n"
fence "a line of inline code in three backticks opens no fence" "\140\140\140x\140\140\140 is inline\n"
fence "an indented fence" "    \140\140\140\n    ~~~\n$EX    \140\140\140\n"
fence "a ~~~ line inside a backtick fence, CRLF" "\140\140\140\r\n~~~\r\n$EX\140\140\140\r\n"
reset
card 01 none '<file path="src/a.ts" mode="create"/>'
printf '<card id="02">\n<must-not/>\n<depends-on>01</depends-on>\n<facts>\n<file path="src/b.ts" mode="create"/>\n</facts>\n</card>\n' > "$T/02-card.md"
expect "a self-closing <must-not/> before <depends-on> hides nothing" 1 "dependent: card 02 depends on card 01" "" -- --group 01,02

# Which file is a card (templates/blocks/card-file.md, as ccm-work's card-set-lint reads it): a numbered notes file, a 00- overview holding a
# <card> line and a 1-a.md beside an index naming 11-a.md are none; a notes file the index names is one.
reset
card 02 none '<file path="src/a.ts" mode="create"/>'
card 04 02 '<file path="src/b.ts" mode="create"/>'
printf '# Probe results\n\nnotes\n' > "$T/03-notes.md"; printf '# Overview\n\n<card id="00">\n' > "$T/00-OVERVIEW.md"; printf '# 1\n\nnotes\n' > "$T/1-a.md"
printf '# Index\n\nCard 11 is 11-a.md.\n\n| # | Card | Status |\n|---|---|---|\n| 02 | two | pending |\n| 04 | four | pending |\n' > "$T/00-INDEX.md"
expect "a notes file, a 00- overview and a 1-a.md beside 11-a.md are no cards" 0 "^level 0: 02$" "no-files" --
expect "a group naming the notes file's number names no card" 3 "no card 03" "" -- --group 02,03
printf '| 03 | the probe | pending |\n' >> "$T/00-INDEX.md"
expect "twin: a numbered file whose number opens an index row is a card" 0 "no-files: card 03" "" --
printf '| 05 | no dash | pending |\n' >> "$T/00-INDEX.md"; printf '# 5\n' > "$T/05.md"
expect "twin: so is one with no dash in its name (05.md)" 0 "no-files: card 05" "" --
reset
printf '# Probe results\n' > "$T/03-notes.md"; printf '# Overview\n\n<card id="00">\n' > "$T/00-OVERVIEW.md"
expect "a set holding only notes and an overview has no cards" 3 "no cards" "" --

# The milestone heading (templates/blocks/milestone-heading.md, shared with ccm-work's parts/taskmaster/scripts/index-lint.sh and park-check.sh).
reset
card 01 none '<file path="src/a/x.ts" mode="create"/>'
printf '## Milestone 2 — second\nFiles: src/a/\nCards: 01\n\n## milestone 3\nFiles: src/b/\n\n### Milestone\nFiles: src/a/\n\n## Milestones\nFiles: src/a/\n\n## Plan by milestone (overview)\nFiles: src/c/\n' > "$T/00-INDEX.md"
ix "## Milestone 2 — title reads as milestone 2" 0 "^milestone 2: eligible" ""
ix "## milestone 3, lowercase and with no title, reads as milestone 3" 0 "^milestone 3: eligible" ""
ix "### Milestone with no id and ## Milestones are none, so their Files: lines overlap nothing" 0 "" "^milestone ##* Milestone"
ix "a heading that merely holds milestone and a space is one, by its whole line" 0 "^milestone ## Plan by milestone (overview): eligible" ""

# A CRLF index: a milestone id read from a heading with no title would end in CR ("milestone A\r: …"); a Files: path loses its CR either way.
reset
card 01 none '<file path="src/a/x.ts" mode="create"/>'
card 02 none '<file path="src/a/y.ts" mode="create"/>'
printf '### Milestone A\r\nFiles: src/a/\r\nCards: 01\r\n\r\n### Milestone B\r\nFiles: src/a/y.ts\r\nCards: 02\r\n' > "$T/00-INDEX.md"
ix "a CRLF index: milestone B's id and its overlap read without CR" 0 "milestone B: serial — overlaps A on src/a/y.ts" ""
ix "a CRLF index: milestone A's too" 0 "milestone A: serial — overlaps B on src/a/y.ts" ""

# A Latin-1 byte in a <file> path: in a UTF-8 locale GNU grep drops the match, so both cards would read as no-files. Only where that hazard exists.
case "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" in
  "$(printf 'Caf\351')") printf 'SKIP: Latin-1 <file> path: grep keeps the line under C.UTF-8 here, so the hazard is absent\n' ;;
  *) reset
     printf '<card id="01">\n<depends-on>none</depends-on>\n<facts>\n<file path="src/caf\351.py" mode="create"/>\n</facts>\n</card>\n' > "$T/01-card.md"
     printf '<card id="02">\n<depends-on>none</depends-on>\n<facts>\n<file path="src/caf\351.py" line="1" mode="edit">x</file>\n</facts>\n</card>\n' > "$T/02-card.md"
     out=$(LC_ALL=C.UTF-8 bash "$C" --dir "$T" --group 01,02 2>&1); rc=$?
     if [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'overlap: cards 01 and 02 both write src/caf'; then ok "a Latin-1 <file> path is read in a UTF-8 locale"
     else bad "a Latin-1 <file> path in a UTF-8 locale (rc=$rc out=$out)"; fi ;;
esac

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
