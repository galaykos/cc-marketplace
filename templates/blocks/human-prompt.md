# Shared block templates/blocks/human-prompt.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/human-prompt.md
# cc_human_jq prints jq definitions over one transcript entry, for a filter to put first: atext (its text blocks, joined),
#   utext (its text, a string or blocks), lead (utext less one leading space or newline), ide_skip (a user entry with its leading
#   <ide_…>…</ide_…> context cut, kept whole when that is all it holds), human (a message the user typed: type user, not isMeta,
#   no isCompactSummary or tool_result, and lead opening with no harness frame: a task notification, a slash or local command's tags,
#   a system reminder, a relayed <hc from=…> or <relay from=…> prompt, IDE context alone, the Create PR button, a ! shell line or its
#   output, another session's or a CI event, [SYSTEM NOTIFICATION, Stop hook feedback:, Caveat:), cmd_args (a slash command's
#   <command-args> text) and typed (a slash command: no compaction summary, lead opening with <command-message> or <command-name>,
#   cmd_args holding more than blanks): `human or typed` is the person asking. ide_skip goes first.
# Misses: a harness frame not in that list, read as typed; a subagent's prompt (isSidechain), which a caller that can see one rules out.
cc_human_jq() {
  printf '%s\n' '
  def atext: [(.message.content // [])[]? | select(type == "object" and .type == "text") | .text] | join("\n");
  def utext: if (.message.content | type) == "string" then .message.content else atext end;
  def lead: utext | ltrimstr(" ") | ltrimstr("\n");
  def human: .type == "user" and (.isMeta != true) and (.isCompactSummary | not)
    and ([(.message.content // [])[]? | select(type == "object" and .type == "tool_result")] | length) == 0
    and (lead as $l | any("<task-notification", "<command-name>", "<command-message>", "<command-args>", "<local-command-",
      "<system-reminder>", "<hc from=", "<relay from=", "<ide_", "<create-pr-command>", "<bash-input>", "<bash-stdout>", "<bash-stderr>",
      "<agent-message", "<cross-session-message", "<ci-monitor-event", "<side-sessions-event", "[SYSTEM NOTIFICATION",
      "Stop hook feedback:", "Caveat:", "Another Claude session sent"; . as $p | $l | startswith($p)) | not);
  def cmd_args: [utext | capture("<command-args>(?<a>[\\s\\S]*?)</command-args>") | .a] | first // "";
  def typed: .type == "user" and (.isMeta != true) and (.isCompactSummary | not) and (.message.content | type == "string")
    and (lead | startswith("<command-message>") or startswith("<command-name>")) and (cmd_args | test("\\S"));
  def ide_skip: if .type == "user" and (.message.content | if type == "string" then contains("<ide_")
      elif type == "array" then any(.[]; type == "object" and .type == "text" and (.text | type == "string" and contains("<ide_")))
      else false end) then .message.content |= (
      def strip: sub("^\\s*(<ide_[a-z_]+>[\\s\\S]*?</ide_[a-z_]+>\\s*)+"; "");
      if type == "string" then (strip as $s | if $s == "" then . else $s end)
      elif type == "array" then ([ .[] | if type == "object" and .type == "text" then .text |= strip else . end
          | select((type == "object" and .type == "text" and .text == "") | not) ] as $s | if ($s | length) == 0 then . else $s end)
      else . end) else . end;'
}
