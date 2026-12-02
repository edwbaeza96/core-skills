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

if [[ -d "$dir/.claude/skills" ]]; then
  for s in "$dir"/.claude/skills/*/SKILL.md; do
    [[ -f "$s" ]] || continue
    [[ "$(head -1 "$s")" == "---" ]] || err "$s: frontmatter must start on line 1"
    name=$(awk '/^---/{n++; next} n==1 && /^name:/{sub(/^name:[[:space:]]*/,""); print; exit}' "$s")
    [[ "$name" == "$(basename "$(dirname "$s")")" ]] || err "$s: name '$name' must match its folder"
  done
fi

[[ "$fail" -eq 0 ]] && echo "OK: $dir complies with the AI harness standard"
exit "$fail"
