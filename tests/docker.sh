#!/usr/bin/env bash
# Builds the Docker image, starts it as the README says, and uses it. Needs Docker and git.
# shellcheck disable=SC2016     # those variables are expanded inside the container
set -euo pipefail
cd "$(dirname "$0")/.."

work=$(mktemp -d)
export WORKSPACE=$work/project PORT=${PORT:-4797}
mechanus() { docker compose -p mechanus-test "$@"; }
inside() { mechanus exec -T mechanus bash -c "$1"; }
fail() { echo "FAIL: $1" >&2; mechanus logs --tail 50 >&2 || true; exit 1; }
trap 'mechanus down --volumes --rmi local > /dev/null 2>&1' EXIT

answer() { curl -s -o /dev/null -w '%{http_code}' "$@" "http://127.0.0.1:$PORT/api/info" || true; }
start() {     # and wait for the web UI, that answers 401 to who has no password
  mechanus up -d
  for _ in $(seq 90); do [ "$(answer)" != 401 ] || return 0; sleep 1; done
  fail "the web UI does not answer"
}

echo "== build"
for _ in 1 2 3; do if docker pull -q ubuntu:24.04; then break; fi; sleep 15; done
mechanus build --quiet

echo "== first start, without a key"
git init -q -b main "$WORKSPACE"        # it belongs to you, not to root
start
password=$(inside '. /etc/mechanus/web.env; echo "$OPENCODE_SERVER_PASSWORD"')
[ "$(answer -u "opencode:$password")" = 200 ] || fail "the password does not work"
[ "$(inside 'ls ~/.config/opencode/agents | wc -l')" = 4 ] || fail "the four agents are not there"
inside 'grep -q "^model: opencode/" ~/.config/opencode/agents/ASU-001.md' || fail "no key: not the free model"
inside 'cd /workspace && git commit -q --allow-empty -m first && git worktree add -q /tmp/w -b try' || fail "git does not work on the project"

echo "== a key arrives: new container, same settings"
inside 'git config --global user.name Me'
export DEEPSEEK_API_KEY=sk-test-not-a-key
start
inside 'grep -q "^model: deepseek/" ~/.config/opencode/agents/ASU-001.md' || fail "the agents do not use the key"
[ "$(answer -u "opencode:$password")" = 200 ] || fail "the password has changed"
[ "$(inside 'git config --global user.name')" = Me ] || fail "the git settings are lost"
if grep -q "$DEEPSEEK_API_KEY" <<< "$(mechanus logs 2>&1)"; then fail "the key is in the logs"; fi
echo "docker.sh: all tests passed"
