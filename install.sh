#!/usr/bin/env bash
# install.sh — add the MECHANUS method (one skill and its agents) to the tool you already use.
#
#   ./install.sh claude             Claude Code: skill, builder, arbiter
#   ./install.sh opencode           OpenCode: skill, MONOLITH-00, ASU-001, ARBITER, RECON
#   ./install.sh model              OpenCode: choose the model again
#   ./install.sh model free         ... without questions: deepseek, free, or provider/model
#   ./install.sh remove claude      take back only what this script added
#   ./install.sh remove opencode
#
# Run it again to update. Your settings, your agents and the models you chose stay.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
opencode=${XDG_CONFIG_HOME:-$HOME/.config}/opencode
claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
originals=$opencode/mechanus        # the agents as we installed them: shows what you changed
free_model=opencode/deepseek-v4.1-flash-free        # works without any key
changed=no

finish() { if [ $changed = no ]; then echo "Nothing to change."; else echo "Done. $1"; fi; }
stop() { echo "error: $1. Nothing was changed." >&2; exit 1; }
usage() { awk 'NR > 1 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$0"; exit "$1"; }

# --- Links (skill, Claude Code agents) ----------------------------------------
# A link is ours if it points to <a MECHANUS copy>/$1, or to one that is no longer there.
is_ours() {
  local target copy
  [ -L "$2" ] || return 1
  target=$(readlink "$2")
  copy=${target%/"$1"}
  [ "$copy" != "$target" ] || return 1
  [ -f "$copy/skills/mechanus/SKILL.md" ] || [ ! -e "$target" ]
}
check_link() {
  if [ -e "$2" ] || [ -L "$2" ]; then
    is_ours "$1" "$2" || stop "$2 already exists and is yours: rename it first"
  fi
}
make_link() {
  if [ "$(readlink "$2" || true)" = "$repo/$1" ]; then return 0; fi
  changed=yes
  mkdir -p "$(dirname "$2")"
  ln -sfn "$repo/$1" "$2"
}
remove_link() { if is_ours "$1" "$2"; then rm "$2"; fi; }

# --- Claude Code --------------------------------------------------------------
claude_files="skills/mechanus claude/agents/builder.md claude/agents/arbiter.md"

install_claude() {
  local file
  for file in $claude_files; do check_link "$file" "$claude/${file#claude/}"; done
  for file in $claude_files; do make_link "$file" "$claude/${file#claude/}"; done
  finish "Open Claude Code in your project and write: work issue #1 with mechanus"
}
remove_claude() {
  local file
  for file in $claude_files; do remove_link "$file" "$claude/${file#claude/}"; done
  echo "Removed from Claude Code."
}

# --- OpenCode -----------------------------------------------------------------
model_line() { grep -m1 '^model:' "$1" || true; }
same_except_model() { [ "$(grep -v '^model:' "$1")" = "$(grep -v '^model:' "$2")" ]; }

# Copy $1 to $2 in one step, so an interruption never leaves half a file.
# With $3, use that model line instead of ours ("" means no model line).
put() {
  local after=mode
  if grep -q '^model:' "$1"; then after=model; fi
  if [ $# = 3 ]; then
    LINE=$3 AFTER="^$after:" awk '
      !done && $0 ~ ENVIRON["AFTER"] {
        done = 1
        if ($0 !~ /^model:/) print
        if (ENVIRON["LINE"] != "") print ENVIRON["LINE"]
        next
      }
      { print }' "$1" > "$2.tmp"
  else
    cp "$1" "$2.tmp"
  fi
  if cmp -s "$2.tmp" "$2"; then rm "$2.tmp"; return 0; fi
  changed=yes
  mv -f "$2.tmp" "$2"
}

check_agent() {       # is the name free, or already ours?
  local file=$opencode/agents/$1.md config
  [ ! -e "$opencode/agent/$1.md" ] || stop "you already have an agent named $1 in $opencode/agent: rename it first"
  for config in "$opencode/opencode.json" "$opencode/opencode.jsonc"; do
    if [ -f "$config" ] && grep -Eq "\"$1\"[[:space:]]*:" "$config"; then
      stop "$config already defines the agent $1: remove it there first, and write its model in $file afterwards"
    fi
  done
  if [ -L "$file" ]; then stop "$file is a link: rename it first"; fi
  if [ -e "$file" ] && [ ! -e "$originals/$1.md" ] && ! cmp -s "$file" "$repo/agents/$1.md"; then
    stop "you already have an agent named $1: rename it first"
  fi
}

install_agent() {
  local ours=$repo/agents/$1.md yours=$opencode/agents/$1.md original=$originals/$1.md
  if [ ! -e "$yours" ] || [ ! -e "$original" ] || cmp -s "$yours" "$original"; then
    put "$ours" "$original"
    put "$ours" "$yours"
  elif same_except_model "$yours" "$original"; then
    put "$ours" "$original"
    put "$ours" "$yours" "$(model_line "$yours")"
    if [ ! -e "$originals/free-for-now" ]; then echo "$1: updated, with the model you chose"; fi
  else
    put "$ours" "$original"
    echo "$1: you edited it, so it stays as it is. The new version is in $original"
  fi
}

# --- Which model the OpenCode agents use ---------------------------------------
# DeepSeek is the one MECHANUS was tried with. Without its key: ask, or use a free model.
has_deepseek_key() { [ -n "${DEEPSEEK_API_KEY:-}" ] || key_is_saved; }
key_is_saved() {
  grep -Eqs '"deepseek"[[:space:]]*:' "$opencode/opencode.json" \
    "$opencode/opencode.jsonc" "${XDG_DATA_HOME:-$HOME/.local/share}/opencode/auth.json"
}

is_model() { case "$1" in deepseek | free | */*) return 0 ;; *) return 1 ;; esac; }

# set_model <deepseek, free, or provider/model> [only agents that now use this model]
set_model() {
  local original agent line
  [ -d "$originals" ] || stop "MECHANUS is not installed in OpenCode: run ./install.sh opencode first"
  is_model "$1" || stop "unknown model: $1. Write deepseek, free, or provider/model"
  case "$1" in
    deepseek) line="" ;;
    free) line="model: $free_model" ;;
    *) line="model: $1" ;;
  esac
  rm -f "$originals/free-for-now"
  for original in "$originals"/*.md; do
    agent=$opencode/agents/$(basename "$original")
    [ -e "$agent" ] || continue           # you deleted it
    if [ -n "${2:-}" ] && [ "$(model_line "$agent")" != "model: $2" ]; then continue; fi
    # Only the model changes: what you wrote in the agent stays.
    put "$agent" "$agent" "${line:-$(model_line "$original")}"
  done
  if [ "$1" = free ]; then
    echo "The agents use $free_model: no key and no cost, enough for a few issues, then OpenCode has a usage limit."
    echo "Before using it on private code, check what the provider does with your data."
  fi
}

# Puts the answer in $chosen, before anything is installed.
ask_model() {
  local answer
  cat <<TEXT
Which model should the agents use?
  1) DeepSeek      a few cents per issue; the one MECHANUS was tried with. It needs a key.
  2) Free          no key and no cost; enough for a few issues, then it has a usage limit.
  3) Another one   any model that "opencode models" lists.
TEXT
  read -r -p "1, 2 or 3? [1] " answer
  case "$answer" in
    2) chosen=free ;;
    3) read -r -p "Its name, as provider/model: " chosen ;;
    *) chosen=deepseek ;;
  esac
  is_model "$chosen" || stop "unknown model: $chosen. It must be written as provider/model"
}

first_model() {       # after the first installation
  if [ -n "$chosen" ]; then
    set_model "$chosen"
  elif ! has_deepseek_key; then
    set_model free
    touch "$originals/free-for-now"
    echo "No DeepSeek key found. To change model: $repo/install.sh model"
  fi
  if [ "${chosen:-deepseek}" = deepseek ] && [ ! -e "$originals/free-for-now" ] && ! key_is_saved; then
    echo "OpenCode needs your DeepSeek key: opencode auth login deepseek"
  fi
}

install_opencode() {
  local file first=no chosen=""
  check_link skills/mechanus "$opencode/skills/mechanus"
  for file in "$repo"/agents/*.md; do check_agent "$(basename "$file" .md)"; done

  if [ ! -d "$originals" ]; then
    first=yes
    if [ -t 0 ] && ! has_deepseek_key; then ask_model; fi
  fi
  mkdir -p "$opencode/agents" "$originals"
  make_link skills/mechanus "$opencode/skills/mechanus"
  for file in "$repo"/agents/*.md; do install_agent "$(basename "$file" .md)"; done
  if [ $first = yes ]; then
    first_model
  elif [ -e "$originals/free-for-now" ] && has_deepseek_key; then
    set_model deepseek "$free_model"
    echo "Found the DeepSeek key: the agents use it now."
  fi
  finish "Open OpenCode in your project, choose the agent MONOLITH-00 and write: work issue #1"
}

remove_opencode() {
  local original yours
  remove_link skills/mechanus "$opencode/skills/mechanus"
  for original in "$originals"/*.md; do
    [ -e "$original" ] || continue
    yours=$opencode/agents/$(basename "$original")
    if [ -e "$yours" ] && ! same_except_model "$yours" "$original"; then
      echo "Kept $yours: you edited it"
    else
      rm -f "$yours"
    fi
    rm "$original"
  done
  rm -f "$originals/free-for-now"
  if [ -d "$originals" ]; then rmdir "$originals"; fi
  echo "Removed from OpenCode."
}

case "${1:-} ${2:-}" in
  "claude ") install_claude ;;
  "opencode ") install_opencode ;;
  "model ") if [ -t 0 ]; then ask_model; set_model "$chosen"; else usage 2 >&2; fi ;;
  "model "*) set_model "$2" ;;
  "remove claude") remove_claude ;;
  "remove opencode") remove_opencode ;;
  "-h " | "--help ") usage 0 ;;
  *) usage 2 >&2 ;;
esac
