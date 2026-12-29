#!/usr/bin/env bash
# Sets up this machine for real, as docs/homelab.md says. Only for the CI: it changes the system.
set -euo pipefail
cd "$(dirname "$0")/.."
[ "${CI:-}" = true ] || { echo "This installs MECHANUS on this computer: only the CI runs it." >&2; exit 2; }

log=$(mktemp)
key=sk-test-not-a-key
fail() { echo "FAIL: $1" >&2; sudo journalctl -u opencode-web -n 50 --no-pager >&2 || true; exit 1; }
set_up() { sudo DEEPSEEK_API_KEY=$key bash bin/new-lxc.sh -e mechanus_dir="$PWD" "$@" 2>&1 | tee "$log"; }
answer() { curl -s -o /dev/null -w '%{http_code}' "$@" http://127.0.0.1:4096/api/info || true; }

echo "== lint"
uvx -q --from ansible-lint==26.11.1 --with ansible-core==2.22.1 ansible-lint --offline ansible/

echo "== new machine"
set_up
systemctl is-active --quiet opencode-web || fail "the service is not running"
systemctl is-enabled --quiet opencode-web || fail "the service does not start at boot"
[ "$(answer)" = 401 ] || fail "it answers without a password"
password=$(sudo sed -n 's/^OPENCODE_SERVER_PASSWORD=//p' /etc/mechanus/web.env)
[ "$(answer -u "opencode:$password")" = 200 ] || fail "the password does not work"

echo "== again: nothing to change"
set_up
grep -Eq 'changed=0 .*failed=0' "$log" || fail "the second run changes something"

echo "== another port, first only shown and then done"
set_up --check --diff -e mechanus_port=4100
if grep -qF -e "$key" -e "$password" "$log"; then fail "a secret is in the output"; fi
[ "$(answer)" = 401 ] || fail "--check changed something"
set_up -e mechanus_port=4100
curl -sf -o /dev/null -u "opencode:$password" http://127.0.0.1:4100/api/info || fail "the new port does not answer"
echo "machine.sh: all tests passed"
