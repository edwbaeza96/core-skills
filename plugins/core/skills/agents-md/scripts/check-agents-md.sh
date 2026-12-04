#!/usr/bin/env bash
# Validates a repo against the AI harness standard. Usage: check-agents-md.sh [repo_dir]
# Exit 0 = compliant, 1 = violations (printed one per line).
set -uo pipefail
dir="${1:-.}"
fail=0
err() { echo "FAIL: $*"; fail=1; }

agents="$dir/AGENTS.md"
[[ -f "$agents" ]] || { err "AGENTS.md missing"; exit 1; }

expected=(
  "## Propósito"
  "## Comandos"
  "## Mapa"
  "## Invariantes"
  "## Trampas conocidas"
  "## Ramas y despliegue"
  "## Lectura bajo demanda"
)
actual=()
while IFS= read -r line; do actual+=("$line"); done < <(awk '/^```/{c=!c} !c && /^## /' "$agents")

if [[ "${#actual[@]}" -ne "${#expected[@]}" ]]; then
  err "AGENTS.md has ${#actual[@]} level-2 headings, expected ${#expected[@]}"
fi
for i in "${!expected[@]}"; do
  [[ "${actual[$i]:-}" == "${expected[$i]}" ]] || err "heading $((i + 1)) is '${actual[$i]:-<none>}', expected '${expected[$i]}'"
done

lines=$(wc -l < "$agents" | tr -d ' ')
[[ "$lines" -le 150 ]] || err "AGENTS.md has $lines lines (max 150)"

head -1 "$agents" | grep -q '^# ' || err "AGENTS.md line 1 must be a level-1 title"

for f in CLAUDE.md GEMINI.md; do
  if [[ ! -f "$dir/$f" ]]; then
    err "$f missing"
  elif [[ -L "$dir/$f" ]]; then
    err "$f is a symlink (must be a tracked file containing @AGENTS.md)"
  elif [[ "$(tr -d '[:space:]' < "$dir/$f")" != "@AGENTS.md" ]]; then
    err "$f must contain exactly '@AGENTS.md'"
  fi
done

if [[ -f "$dir/PROJECT.md" ]]; then
  plines=$(wc -l < "$dir/PROJECT.md" | tr -d ' ')
  [[ "$plines" -le 400 ]] || err "PROJECT.md has $plines lines (max 400; split into docs/domain/)"
  grep -q '@PROJECT.md' "$agents" && err "AGENTS.md must not @import PROJECT.md"
fi

# Local skills: single source in .agents/skills (read natively by Codex,
# Antigravity and OpenCode) plus one relative symlink per skill for Claude Code.
skills_dir="$dir/.agents/skills"
if [[ -d "$skills_dir" ]]; then
  for s in "$skills_dir"/*/SKILL.md; do
    [[ -f "$s" ]] || continue
    slug=$(basename "$(dirname "$s")")
    rel=".agents/skills/$slug/SKILL.md"
    [[ "$(head -1 "$s")" == "---" ]] || err "$rel: frontmatter must start on line 1"
    fm=$(awk 'NR==1 && /^---/{f=1; next} f && /^---/{exit} f' "$s")
    name=$(printf '%s\n' "$fm" | awk '/^name:/{sub(/^name:[[:space:]]*/,""); print; exit}')
    [[ "$name" == "$slug" ]] || err "$rel: name '$name' must match its folder"
    desc=$(printf '%s\n' "$fm" | awk '/^description:/{f=1; sub(/^description:[[:space:]]*[>|]?-?[[:space:]]*/,""); printf "%s ", $0; next} f && /^[A-Za-z_-]+:/{exit} f{gsub(/^[[:space:]]+/,""); printf "%s ", $0}')
    dlen=$(printf '%s' "$desc" | wc -m | tr -d ' ')
    [[ "$dlen" -gt 1 ]] || err "$rel: description is empty"
    [[ "$dlen" -le 1025 ]] || err "$rel: description has $dlen characters (max 1024)"
    extra=$(printf '%s\n' "$fm" | awk -F: '/^[A-Za-z_-]+:/{print $1}' | grep -vE '^(name|description)$' | tr '\n' ' ')
    [[ -z "$extra" ]] || err "$rel: agent-specific frontmatter keys not allowed: $extra"
    slines=$(wc -l < "$s" | tr -d ' ')
    [[ "$slines" -lt 500 ]] || err "$rel: $slines lines (must be under 500)"
    sbytes=$(wc -c < "$s" | tr -d ' ')
    [[ "$sbytes" -lt 24000 ]] || err "$rel: $sbytes bytes (must be under 24000)"
    if grep -nE '\$ARGUMENTS|\$\{?CLAUDE_[A-Z_]+\}?|mcp__[a-z]' "$s" > /dev/null; then
      err "$rel: agent-specific substitution or tool id ($(grep -noE '\$ARGUMENTS|\$\{?CLAUDE_[A-Z_]+\}?|mcp__[a-zA-Z_]+' "$s" | head -3 | tr '\n' ' '))"
    fi
    if grep -nE '`(Read|Edit|Write|Bash|Grep|Glob|WebFetch|WebSearch|ToolSearch|TodoWrite)`' "$s" > /dev/null; then
      err "$rel: agent-specific tool name ($(grep -noE '`(Read|Edit|Write|Bash|Grep|Glob|WebFetch|WebSearch|ToolSearch|TodoWrite)`' "$s" | head -3 | tr '\n' ' '))"
    fi
    link="$dir/.claude/skills/$slug"
    if [[ ! -L "$link" ]]; then
      err ".claude/skills/$slug must be a symlink to ../../.agents/skills/$slug"
    elif [[ "$(readlink "$link")" != "../../.agents/skills/$slug" ]]; then
      err ".claude/skills/$slug points to '$(readlink "$link")' (expected ../../.agents/skills/$slug)"
    fi
  done
fi

# Nothing real may be tracked under .claude/skills: only symlinks.
if git -C "$dir" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  while read -r mode _ _ path; do
    [[ -z "${mode:-}" || "$mode" == "120000" ]] || err "$path: tracked content under .claude/skills must be a symlink into .agents/skills"
  done < <(git -C "$dir" ls-files -s -- .claude/skills)
fi

[[ "$fail" -eq 0 ]] && echo "OK: $dir complies with the AI harness standard"
exit "$fail"
