#!/usr/bin/env bash
# Tests of install.sh, each in an empty home. Run: bash tests/install.sh
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
unset XDG_CONFIG_HOME CLAUDE_CONFIG_DIR
fail() { echo "FAIL: $1" >&2; exit 1; }
new_home() { HOME="$(mktemp -d)/a home"; mkdir "$HOME"; export HOME; oc=$HOME/.config/opencode; cl=$HOME/.claude; }
state() { (cd "$HOME" && find . -type f -exec cksum {} + && find . -type l -exec ls -l {} +) 2>/dev/null | sort; }
quiet() { "$@" >/dev/null 2>&1; }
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
after=$(state); ./install.sh opencode | grep -qx "Nothing to change." || fail "second run says it changed something"; [ "$after" = "$(state)" ] || fail "second run changed something"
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
./install.sh --help | grep -q 'remove claude' || fail "help"
echo "install.sh: all tests passed"
