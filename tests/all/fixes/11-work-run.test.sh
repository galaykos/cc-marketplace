#!/usr/bin/env bash
# Suite and card receipts: recorded and looked up with the command lines the pages print.
. "$(dirname "$0")/setup.sh"

wb=$T/wb; cr=$work/parts/task-runner/scripts/check-receipt.sh; rf=$work/parts/git-workflow/scripts/receipt-fresh.sh
page=$work/skills/task-execution/references/range-verification.md
mkdir -p "$wb" && git -C "$wb" init -q && git -C "$wb" -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -q --allow-empty -m one
# wb_line <regex> <command>: the page's command line with its <…> command filled in, run in the project.
wb_line() {
  local l; l=$(grep -oE "check-receipt\.sh $1[^\`]*" "$page" | head -1); l=${l#check-receipt.sh }
  l=${l//<id>/01}; l=${l//<whole suite>/"$2"}; l=${l//<suite>/"$2"}; l=${l//<verify command>/"$2"}
  (cd "$wb" && eval "bash \"\$cr\" $l") 2>&1
}

wb_line 'run --name suite' 'true && false' >/dev/null
out=$(cd "$wb" && bash "$cr" check --name suite 2>&1)
[[ "$out" == stale:* ]] && ok "a suite whose second half is red leaves no fresh receipt" || bad "a suite whose second half is red leaves no fresh receipt" "$out"

wb_line 'run --name card-' 'true && echo "a b"' >/dev/null
out=$(wb_line 'check --name card-' 'true && echo "a b"')
[[ "$out" == fresh:* ]] && ok "a card's compound verify is found again by the page's check line" || bad "a card's compound verify is found again by the page's check line" "$out"

s="true && printf '%s' \"it's\""
(cd "$wb" && bash "$cr" run --name whole -- bash -c "$s") >/dev/null 2>&1
for f in "$cr check" "$rf"; do
  out=$(cd "$wb" && bash $f --name whole --cmd "$s" 2>&1); other=$(cd "$wb" && bash $f --name whole --cmd true 2>&1)
  [[ "$out" == fresh:* && "$other" == "stale: recorded command differs"* ]] && ok "${f##*/}: the plain command finds its receipt, another does not" \
    || bad "${f##*/}: the plain command finds its receipt, another does not" "$out / $other"
done

finish
