#!/usr/bin/env bash
# At every start: put the keys and the password in place, then open the web UI.
set -euo pipefail

if ! ansible-playbook -i localhost, -c local /mechanus/ansible/playbook.yml \
  -e mechanus_dir=/mechanus -e mechanus_service=false --tags config,agents,password > /tmp/setup.log 2>&1; then
  cat /tmp/setup.log >&2
  exit 1
fi

set -a
# shellcheck source=/dev/null
. /etc/mechanus/web.env
set +a

echo
echo "MECHANUS is ready:  http://localhost:${PORT:-4096}"
echo "User:               $OPENCODE_SERVER_USERNAME"
echo "Password:           $OPENCODE_SERVER_PASSWORD"
grep -h '^model:' /root/.config/opencode/agents/MONOLITH-00.md | sed 's/^model: */Model:              /'
echo
exec opencode serve --hostname 0.0.0.0 --port 4096
