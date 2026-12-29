#!/usr/bin/env bash
# The quick checks: scripts, installer, documents. Needs uv (https://docs.astral.sh/uv/).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== scripts"
git ls-files -z '*.sh' | xargs -0 -n1 bash -n
git ls-files -z '*.sh' | xargs -0 uvx -q --from shellcheck-py==0.12.0.1 shellcheck
echo "== documents and agents"
python3 tests/documents.py
echo "== installer"
bash tests/install.sh
