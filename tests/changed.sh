#!/usr/bin/env bash
# Says which slow jobs of the CI are needed: changed.sh <commit to compare with>
# Without a commit to compare with, or if the CI itself changed: all of them.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! files=$(git diff --no-renames --name-only "${1:-none}...HEAD" 2>/dev/null); then files=.github/; fi
needed() {
  if grep -Eq "^(\.github/|tests/changed\.sh|$2)" <<< "$files"; then echo "$1=yes"
  elif [ $? = 1 ]; then echo "$1=no"
  else exit 2; fi     # a mistake in the expression
}
needed docker  'Dockerfile|\.dockerignore|docker|ansible/|install\.sh|opencode\.json|tests/docker\.sh'
needed machine 'ansible/|\.ansible-lint|bin/new-lxc\.sh|install\.sh|opencode\.json|tests/machine\.sh'
needed tofu    'tofu/|tests/tofu\.sh'
needed macos   'install\.sh|agents/|claude/|skills/|tests/install\.sh'
