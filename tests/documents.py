"""Links between our documents, headers of agents and skills, opencode.json.

Links to other sites are not checked: they break without a defect of ours.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

errors = []
files = subprocess.run(["git", "ls-files", "*.md"], capture_output=True, text=True, check=True).stdout.split()


def text_of(path):
    """The document without its code blocks."""
    return re.sub(r"^ *```.*?^ *```", "", Path(path).read_text(encoding="utf-8"), flags=re.S | re.M)


def anchors(path):
    """The names GitHub gives to the titles."""
    titles = re.findall(r"^#+ (.+)$", text_of(path), flags=re.M)
    return {re.sub(r"[^\w\- ]", "", title.lower()).strip().replace(" ", "-") for title in titles}


for file in files:
    for link in re.findall(r"\]\(([^)\s]+)\)", text_of(file)):
        if re.match(r"[a-z]+:", link):
            continue
        name, _, anchor = link.partition("#")
        target = Path(file).parent / name if name else Path(file)
        if not target.exists():
            errors.append(f"{file}: {link}: no such file")
        elif anchor and anchor not in anchors(target):
            errors.append(f"{file}: {link}: no such title")


def check_header(file, wanted):
    parts = Path(file).read_text(encoding="utf-8").split("---\n", 2)
    header = parts[1] if len(parts) == 3 and not parts[0] else ""
    for key, value in wanted.items():
        if not re.search(rf"^{key}: *{value}", header, flags=re.M):
            errors.append(f"{file}: {key} is missing or wrong in the header")


opencode_agents = [file for file in files if file.startswith("agents/")]
for file in opencode_agents:
    check_header(file, {"description": r"\S", "mode": "(primary|subagent)$", "model": r"[\w.-]+/[\w./-]+(#\w+)?$"})
for file in files:
    if file.startswith("claude/agents/") or file.endswith("/SKILL.md"):
        name = Path(file).stem if "agents" in file else Path(file).parent.name
        check_header(file, {"name": f"{name}$", "description": r"\S"})

default = json.loads(Path("opencode.json").read_text(encoding="utf-8"))["default_agent"]
if f"agents/{default}.md" not in opencode_agents:
    errors.append(f"opencode.json: there is no agent {default}")

print("\n".join(errors) or f"{len(files)} documents: ok")
sys.exit(bool(errors))
