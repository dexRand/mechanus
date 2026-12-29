#!/usr/bin/env bash
# Tests of install.sh, each in an empty home. Run: bash tests/install.sh
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
unset XDG_CONFIG_HOME XDG_DATA_HOME CLAUDE_CONFIG_DIR
export DEEPSEEK_API_KEY=test
fail() { echo "FAIL: $1" >&2; exit 1; }
new_home() { HOME="$(mktemp -d)/a home"; mkdir "$HOME"; export HOME; oc=$HOME/.config/opencode; cl=$HOME/.claude; }
state() { (cd "$HOME" && find . -type f -exec cksum {} + && find . -type l -exec ls -l {} +) 2>/dev/null | sort; }
quiet() { "$@" >/dev/null 2>&1; }
changes_nothing() { local out; out=$("$@") && grep -qx "Nothing to change." <<< "$out"; }
refused() {   # the install stops and changes nothing
  local before; before=$(state)
  if quiet ./install.sh "$1"; then fail "$2: not refused"; fi
  [ "$before" = "$(state)" ] || fail "$2: something changed"
}
edit() { sed "$1" "$2" > "$2.t" && mv "$2.t" "$2"; }

# OpenCode: install, repeat, remove
new_home; mkdir -p "$oc/agents"; echo mine > "$oc/agents/MINE.md"
echo '{"theme":"x","default_agent": "MONOLITH-00"}' > "$oc/opencode.json"; before=$(state)
quiet ./install.sh opencode
for a in MONOLITH-00 ASU-001 ARBITER RECON; do cmp -s "agents/$a.md" "$oc/agents/$a.md" || fail "$a missing"; done
[ -f "$oc/skills/mechanus/SKILL.md" ] || fail "skill missing"
if grep -rq '/workspace/mechanus' "$oc"; then fail "fixed path left"; fi
after=$(state); changes_nothing ./install.sh opencode || fail "second run says it changed something"; [ "$after" = "$(state)" ] || fail "second run changed something"
quiet ./install.sh remove opencode; [ "$before" = "$(state)" ] || fail "remove left or took something"

# OpenCode: a newer version arrives (simulated: the installed ones are older)
older() { for f in "$oc/mechanus/$1.md" "$oc/agents/$1.md"; do edit 's/^You are/You were/' "$f"; done; }
new_home; quiet ./install.sh opencode; older ARBITER; older ASU-001; older RECON; older MONOLITH-00
edit 's/^model: .*/model: a|b\&c\/d/' "$oc/agents/ARBITER.md"
edit '/^model: /d' "$oc/agents/RECON.md"
echo "MY RULE" >> "$oc/agents/ASU-001.md"; chmod 444 "$oc/agents/MONOLITH-00.md"
for _ in 1 2; do
  quiet ./install.sh opencode
  cmp -s agents/MONOLITH-00.md "$oc/agents/MONOLITH-00.md" || fail "untouched agent not updated"
  grep -qxF 'model: a|b&c/d' "$oc/agents/ARBITER.md" || fail "chosen model lost"
  grep -q '^You are' "$oc/agents/ARBITER.md" || fail "agent with a chosen model not updated"
  if grep -q '^model:' "$oc/agents/RECON.md"; then fail "removed model line came back"; fi
  grep -qx 'MY RULE' "$oc/agents/ASU-001.md" || fail "edited agent overwritten"
  cmp -s agents/ASU-001.md "$oc/mechanus/ASU-001.md" || fail "new version of an edited agent not left aside"
done
quiet ./install.sh remove opencode
[ "$(ls "$oc/agents")" = "ASU-001.md" ] || fail "remove: the edited agent must stay, the others must go"

# OpenCode: which model
models() { grep -h '^model:' "$oc"/agents/*.md | sort | uniq -c | tr -s ' ' | tr '\n' ';'; }
free=' 4 model: opencode/deepseek-v4.1-flash-free;'
new_home; quiet ./install.sh opencode; ours=$(models)
new_home; DEEPSEEK_API_KEY="" quiet ./install.sh opencode < /dev/null; [ "$(models)" = "$free" ] || fail "no key, no terminal: not the free model"
DEEPSEEK_API_KEY="" changes_nothing ./install.sh opencode < /dev/null || fail "free model: second run"
quiet ./install.sh opencode; [ "$(models)" = "$ours" ] || fail "the key arrived later, the agents stay on the free model"
quiet ./install.sh model free; quiet ./install.sh opencode; [ "$(models)" = "$free" ] || fail "a chosen free model was replaced"
echo "MY RULE" >> "$oc/agents/ASU-001.md"; quiet ./install.sh model some/other
[ "$(models)" = ' 4 model: some/other;' ] || fail "model provider/model"
grep -qx 'MY RULE' "$oc/agents/ASU-001.md" || fail "model: edited agent overwritten"
quiet ./install.sh model deepseek; [ "$(models)" = "$ours" ] || fail "model deepseek"
if quiet ./install.sh model nonsense; then fail "wrong model accepted"; fi
new_home; DEEPSEEK_API_KEY="" quiet ./install.sh opencode < /dev/null; edit 's|^model: .*|model: qwen/mine|' "$oc/agents/ARBITER.md"
quiet ./install.sh opencode; grep -qx 'model: qwen/mine' "$oc/agents/ARBITER.md" || fail "the key arrived and replaced a model written by hand"
grep -q '^model: deepseek/' "$oc/agents/ASU-001.md" || fail "the key arrived, the others did not move"
new_home; quiet ./install.sh opencode; rm "$oc/agents/MONOLITH-00.md"; edit '/^model: /d' "$oc/agents/RECON.md"
quiet ./install.sh model free || fail "model: an agent was deleted"
[ "$(models)" = ' 3 model: opencode/deepseek-v4.1-flash-free;' ] || fail "model: an agent without its model line"
[ "$(head -5 "$oc/agents/RECON.md" | grep -c '^model:')" = 1 ] || fail "model: line in the wrong place"
quiet ./install.sh remove opencode; [ ! -d "$oc/mechanus" ] || fail "remove after model"
new_home; mkdir -p "$HOME/.local/share/opencode"; echo '{"deepseek":{"type":"api"}}' > "$HOME/.local/share/opencode/auth.json"
DEEPSEEK_API_KEY="" quiet ./install.sh opencode < /dev/null; [ "$(models)" = "$ours" ] || fail "key saved in OpenCode not seen"
with_terminal() {      # "script" has other options on a Mac
  if [ "$(uname)" = Darwin ]; then script -q /dev/null "$@"; else script -qec "$*" /dev/null; fi
}
if command -v script >/dev/null; then
  new_home; printf '2\n' | DEEPSEEK_API_KEY="" with_terminal ./install.sh opencode > "$HOME/out"
  grep -q '1, 2 or 3' "$HOME/out" || fail "with a terminal it must ask"
  [ "$(models)" = "$free" ] || fail "answer 2"
  new_home; before=$(state)
  printf '3\ngpt\n' | DEEPSEEK_API_KEY="" with_terminal ./install.sh opencode > /dev/null || true
  [ "$before" = "$(state)" ] || fail "wrong model name: something was installed"
fi

# OpenCode: interrupted at the second agent
new_home; mkdir -p "$oc/agents" "$oc/mechanus"; cp agents/ARBITER.md "$oc/mechanus/"; cp agents/ARBITER.md "$oc/agents/"; cp agents/ASU-001.md "$oc/mechanus/"
quiet ./install.sh opencode || fail "cannot resume after an interruption"
[ "$(find "$oc/agents" -name '*.md' | wc -l)" -eq 4 ] || fail "resume incomplete"

# OpenCode: names already taken
new_home; mkdir -p "$oc/agents"; echo mine > "$oc/agents/RECON.md"; refused opencode "agent of the user"
new_home; mkdir -p "$oc/agent"; echo mine > "$oc/agent/RECON.md"; refused opencode "agent in the singular folder"
new_home; mkdir -p "$oc"; echo '{"agents":{"ARBITER":{"model":"my/one"}}}' > "$oc/opencode.jsonc"; refused opencode "agent in the config"
new_home; mkdir -p "$oc/agents"; ln -s /nowhere "$oc/agents/RECON.md"; refused opencode "dangling link"

# Claude Code: install, repeat, remove
new_home; mkdir -p "$cl/agents"; echo mine > "$cl/agents/mine.md"; before=$(state)
quiet ./install.sh claude; quiet ./install.sh claude
for f in skills/mechanus/SKILL.md agents/builder.md agents/arbiter.md; do [ -s "$cl/$f" ] || fail "claude: $f missing"; done
quiet ./install.sh remove claude; [ "$before" = "$(state)" ] || fail "claude: remove left or took something"

# Claude Code: the repository was moved; a link of the user, also from a similar path
new_home; mkdir -p "$cl/agents"; ln -s /gone/claude/agents/builder.md "$cl/agents/builder.md"
quiet ./install.sh claude; [ "$(readlink "$cl/agents/builder.md")" = "$repo/claude/agents/builder.md" ] || fail "claude: old link not renewed"
new_home; mkdir -p "$cl/agents" "$HOME/dotfiles/claude/agents"; echo mine > "$HOME/dotfiles/claude/agents/builder.md"
ln -s "$HOME/dotfiles/claude/agents/builder.md" "$cl/agents/builder.md"; refused claude "link of the user"
quiet ./install.sh remove claude; [ -L "$cl/agents/builder.md" ] || fail "claude: remove took a link of the user"

if quiet ./install.sh boh; then fail "unknown word accepted"; fi
grep -q 'remove claude' <<< "$(./install.sh --help)" || fail "help"
echo "install.sh: all tests passed"
