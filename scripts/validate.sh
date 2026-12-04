#!/usr/bin/env bash
# Deterministic structure checks for the core-skills plugin marketplace.
# Requires only bash and python3 (stdlib). Usage: bash scripts/validate.sh
# Exit 0 = all checks pass, 1 = at least one failure (printed one per line).
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

python3 -I - "$root" <<'PY'
import json
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
failures = []
checked = {"json": 0, "skills": 0, "plugins": 0}


def fail(msg):
    failures.append(msg)
    print(f"FAIL: {msg}")


def rel(p):
    return p.relative_to(root).as_posix()


# 1. Every JSON file parses.
for path in sorted(root.rglob("*.json")):
    if ".git" in path.relative_to(root).parts:
        continue
    checked["json"] += 1
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except (ValueError, UnicodeDecodeError) as exc:
        fail(f"{rel(path)}: invalid JSON ({exc})")

# 2. Every SKILL.md is portable across Claude Code, Codex, Antigravity and
#    OpenCode: frontmatter on line 1 with only name (== folder) and description
#    (<= 1024 chars), < 500 lines, < 24000 bytes (Antigravity truncates the body
#    there), and no agent-specific substitutions or tool names.
AGENT_TOKENS = re.compile(r"\$ARGUMENTS|\$\{?CLAUDE_[A-Z_]+\}?|mcp__[A-Za-z][A-Za-z0-9_]*")
AGENT_TOOLS = re.compile(
    r"`(Read|Edit|MultiEdit|Write|Bash|Grep|Glob|LS|WebFetch|WebSearch|"
    r"ToolSearch|TodoWrite|NotebookEdit|AskUserQuestion)`"
)
for path in sorted(root.glob("plugins/*/skills/*/SKILL.md")):
    checked["skills"] += 1
    raw = path.read_bytes()
    text = raw.decode("utf-8")
    lines = text.splitlines()
    folder = path.parent.name
    if len(lines) >= 500:
        fail(f"{rel(path)}: {len(lines)} lines (must be < 500)")
    if len(raw) >= 24000:
        fail(f"{rel(path)}: {len(raw)} bytes (must be < 24000)")
    for lineno, line in enumerate(lines, 1):
        for m in AGENT_TOKENS.finditer(line):
            fail(f"{rel(path)}:{lineno}: agent-specific substitution or tool id '{m.group(0)}'")
        for m in AGENT_TOOLS.finditer(line):
            fail(f"{rel(path)}:{lineno}: agent-specific tool name {m.group(0)}")
    if not lines or lines[0].rstrip() != "---":
        fail(f"{rel(path)}: frontmatter '---' must be on line 1")
        continue
    try:
        end = next(i for i in range(1, len(lines)) if lines[i].rstrip() == "---")
    except StopIteration:
        fail(f"{rel(path)}: frontmatter is not closed with '---'")
        continue
    fields = {}
    key = None
    for line in lines[1:end]:
        m = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if m:
            key = m.group(1)
            value = m.group(2).strip()
            fields[key] = "" if value in (">", ">-", "|", "|-") else value
        elif key and line.strip():
            # Continuation of a folded or multi-line scalar.
            fields[key] = (fields[key] + " " + line.strip()).strip()
    fields = {k: v.strip().strip("\"'") for k, v in fields.items()}
    extra = sorted(set(fields) - {"name", "description"})
    if extra:
        fail(f"{rel(path)}: frontmatter keys other than name/description: {', '.join(extra)}")
    name = fields.get("name", "")
    if name != folder:
        fail(f"{rel(path)}: name '{name}' must equal folder '{folder}'")
    description = fields.get("description", "")
    if not description:
        fail(f"{rel(path)}: description is missing or empty")
    elif len(description) > 1024:
        fail(f"{rel(path)}: description has {len(description)} characters (max 1024)")

# 3. Every plugin listed in marketplace.json has .claude-plugin/plugin.json.
market_path = root / ".claude-plugin" / "marketplace.json"
try:
    market = json.loads(market_path.read_text(encoding="utf-8"))
except (OSError, ValueError) as exc:
    fail(f".claude-plugin/marketplace.json: cannot read ({exc})")
    market = {}
for entry in market.get("plugins", []):
    checked["plugins"] += 1
    name = entry.get("name", "<no name>")
    source = entry.get("source")
    if not isinstance(source, str):
        fail(f"marketplace plugin '{name}': source must be a relative path string")
        continue
    manifest = (root / source / ".claude-plugin" / "plugin.json").resolve()
    if not manifest.is_file():
        fail(f"marketplace plugin '{name}': missing {source}/.claude-plugin/plugin.json")
        continue
    try:
        declared = json.loads(manifest.read_text(encoding="utf-8")).get("name")
    except ValueError:
        continue  # already reported by check 1
    if declared != name:
        fail(f"marketplace plugin '{name}': plugin.json name is '{declared}'")

print(
    f"checked {checked['json']} JSON files, {checked['skills']} skills, "
    f"{checked['plugins']} plugins: {len(failures)} failure(s)"
)
sys.exit(1 if failures else 0)
PY
