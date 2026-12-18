#!/usr/bin/env bash
# Deterministic structure checks for the core-skills APM monorepo/marketplace.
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
checked = {"json": 0, "skills": 0, "packages": 0, "marketplaces": 0}


def fail(msg):
    failures.append(msg)
    print(f"FAIL: {msg}")


def rel(p):
    return p.relative_to(root).as_posix()


def parse_top_level_yaml_scalars(path):
    """Read simple top-level `key: value` scalars from an apm.yml (stdlib only)."""
    fields = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith((" ", "\t", "#")):
            continue
        m = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if m and m.group(2).strip():
            val = m.group(2).strip()
            if (val.startswith('"') and val.endswith('"')) or (
                val.startswith("'") and val.endswith("'")
            ):
                val = val[1:-1]
            fields[m.group(1)] = val
    return fields


# 1. Every JSON file parses.
for path in sorted(root.rglob("*.json")):
    if ".git" in path.relative_to(root).parts or "apm_modules" in path.relative_to(root).parts:
        continue
    checked["json"] += 1
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except (ValueError, UnicodeDecodeError) as exc:
        fail(f"{rel(path)}: invalid JSON ({exc})")

# 2. Root apm.yml exists with name and semver version.
root_manifest = root / "apm.yml"
root_version = ""
if not root_manifest.is_file():
    fail("apm.yml: missing root APM manifest")
else:
    root_fields = parse_top_level_yaml_scalars(root_manifest)
    if not root_fields.get("name"):
        fail("apm.yml: missing 'name'")
    root_version = root_fields.get("version", "")
    if not re.match(r"^\d+\.\d+\.\d+", root_version):
        fail(f"apm.yml: version '{root_version}' must be semver (e.g. 1.0.0)")

# 3. Every package under packages/* has an APM-native layout (apm.yml + .apm/skills/)
#    and matches the root lockstep version.
pkg_dirs = sorted(p for p in (root / "packages").iterdir() if p.is_dir()) if (root / "packages").is_dir() else []
if not pkg_dirs:
    fail("packages/: no package directories found")

for pkg_dir in pkg_dirs:
    checked["packages"] += 1
    manifest = pkg_dir / "apm.yml"
    if not manifest.is_file():
        fail(f"{rel(pkg_dir)}: missing apm.yml")
        continue
    fields = parse_top_level_yaml_scalars(manifest)
    name = fields.get("name", "")
    if name != pkg_dir.name:
        fail(f"{rel(manifest)}: name '{name}' must equal folder '{pkg_dir.name}'")
    version = fields.get("version", "")
    if root_version and version != root_version:
        fail(f"{rel(manifest)}: version '{version}' does not match root '{root_version}' (lockstep)")
    if not fields.get("description"):
        fail(f"{rel(manifest)}: missing 'description'")
    if fields.get("includes") != "auto":
        fail(f"{rel(manifest)}: expected 'includes: auto'")
    if (pkg_dir / ".claude-plugin" / "plugin.json").exists():
        fail(f"{rel(pkg_dir)}: unexpected .claude-plugin/plugin.json in APM-native package")
    skills_dir = pkg_dir / ".apm" / "skills"
    if not skills_dir.is_dir() or not list(skills_dir.glob("*/SKILL.md")):
        fail(f"{rel(pkg_dir)}: no skills found under .apm/skills/*/SKILL.md")

# 4. Every SKILL.md is portable across Claude Code, Codex, Antigravity and
#    OpenCode: frontmatter on line 1 with only name (== folder) and description
#    (<= 1024 chars), < 500 lines, < 24000 bytes (Antigravity truncates the body
#    there), and no agent-specific substitutions or tool names.
AGENT_TOKENS = re.compile(r"\$ARGUMENTS|\$\{?CLAUDE_[A-Z_]+\}?|mcp__[A-Za-z][A-Za-z0-9_]*")
AGENT_TOOLS = re.compile(
    r"`(Read|Edit|MultiEdit|Write|Bash|Grep|Glob|LS|WebFetch|WebSearch|"
    r"ToolSearch|TodoWrite|NotebookEdit|AskUserQuestion)`"
)
for path in sorted(root.glob("packages/*/.apm/skills/*/SKILL.md")):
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

# 4b. References shared between skills are copied (an installed skill cannot
#     link into another skill's folder), so every copy must stay identical.
SHARED_REFERENCES = [
    ("packages/core/.apm/skills/deterministify", "packages/core/.apm/skills/create-rule", "references/escalones.md"),
]
for left, right, ref in SHARED_REFERENCES:
    a, b = root / left / ref, root / right / ref
    missing = [rel(x) for x in (a, b) if not x.is_file()]
    if missing:
        fail(f"shared reference missing: {', '.join(missing)}")
    elif a.read_bytes() != b.read_bytes():
        fail(f"{rel(a)} and {rel(b)} must be identical copies (edit both)")

# 5. Generated marketplace catalogs exist and point to valid packages.
expected_catalogs = [
    root / ".claude-plugin" / "marketplace.json",
    root / ".github" / "plugin" / "marketplace.json",
    root / ".agents" / "plugins" / "marketplace.json",
]
for catalog_path in expected_catalogs:
    checked["marketplaces"] += 1
    if not catalog_path.is_file():
        fail(f"{rel(catalog_path)}: missing generated marketplace file (run `apm pack`)")
        continue
    try:
        catalog = json.loads(catalog_path.read_text(encoding="utf-8"))
    except ValueError:
        continue  # already reported by check 1
    for entry in catalog.get("plugins", []):
        name = entry.get("name", "<no name>")
        source = entry.get("source")
        if isinstance(source, dict):
            source = source.get("path")
        if not isinstance(source, str):
            fail(f"{rel(catalog_path)} plugin '{name}': unexpected source {entry.get('source')!r}")
            continue
        pkg_manifest = (root / source / "apm.yml").resolve()
        if not pkg_manifest.is_file():
            fail(f"{rel(catalog_path)} plugin '{name}': missing {source}/apm.yml")

print(
    f"checked {checked['json']} JSON files, {checked['packages']} packages, "
    f"{checked['skills']} skills, {checked['marketplaces']} marketplace catalogs: "
    f"{len(failures)} failure(s)"
)
sys.exit(1 if failures else 0)
PY
