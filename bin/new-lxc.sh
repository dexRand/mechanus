#!/usr/bin/env bash
# new-lxc.sh — set up this machine (Ubuntu 24.04, as root) with the Ansible playbook.
#
#   DEEPSEEK_API_KEY=sk-... bash bin/new-lxc.sh
#
# Run it again at any time: it changes only what is different. Options go to Ansible:
#   bash bin/new-lxc.sh --check --diff       # only say what would change
#   bash bin/new-lxc.sh --tags config        # only one step
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v ansible-playbook >/dev/null; then
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible-core python3-apt
fi
ansible-playbook -i localhost, -c local ansible/playbook.yml "$@"
