#!/usr/bin/env bash
# Gate check of the AI harness: only what makes an agent load the wrong
# instructions or skip a skill without any error. The structure and length of
# AGENTS.md are judgement calls: the agents-md skill audits them, not the gate.
# Usage: check-agents-md.sh [repo_dir]
# Exit 0 = compliant, 1 = violations (printed one per line).
set -uo pipefail
dir="${1:-.}"
fail=0
err() { echo "FAIL: $*"; fail=1; }

agents="$dir/AGENTS.md"
[[ -f "$agents" ]] || { err "AGENTS.md missing"; exit 1; }

# Claude Code and Gemini CLI read AGENTS.md only through this import. A symlink
# is not portable (Windows checkouts, harnesses that do not follow it).
for f in CLAUDE.md GEMINI.md; do
  if [[ -L "$dir/$f" ]]; then
    err "$f is a symlink (must be a tracked file containing @AGENTS.md)"
  elif [[ ! -f "$dir/$f" ]]; then
    err "$f missing (must contain exactly @AGENTS.md)"
  elif [[ "$(tr -d '[:space:]' < "$dir/$f")" != "@AGENTS.md" ]]; then
    err "$f must contain exactly '@AGENTS.md'"
  fi
done

# PROJECT.md is read on demand: an import loads all of it into every session.
# Only a real import counts (line start or after a space), not a mention in code.
import_line=$(grep -nE '(^|[[:space:]])@(\./)?PROJECT\.md' "$agents" | head -1 | cut -d: -f1)
[[ -z "$import_line" ]] || err "AGENTS.md:$import_line imports PROJECT.md; link it from 'Lectura bajo demanda' instead"

# Local skills: single source in .agents/skills (read natively by Codex,
# Antigravity and OpenCode) plus one relative symlink per skill for Claude Code.
# A harness skips, without an error, a skill whose frontmatter it cannot use.
skills_dir="$dir/.agents/skills"
if [[ -d "$skills_dir" ]]; then
  for s in "$skills_dir"/*/SKILL.md; do
    [[ -f "$s" ]] || continue
    slug=$(basename "$(dirname "$s")")
    rel=".agents/skills/$slug/SKILL.md"
    if [[ "$(head -1 "$s")" != "---" ]] || [[ -z "$(awk 'NR>1 && /^---[[:space:]]*$/{print NR; exit}' "$s")" ]]; then
      err "$rel: frontmatter must open on line 1 and close with ---"
      continue
    fi
    fm=$(awk 'NR==1{next} /^---[[:space:]]*$/{exit} {print}' "$s")
    name=$(printf '%s\n' "$fm" | awk '/^name:/{sub(/^name:[[:space:]]*/,""); gsub(/["'\'']/,""); print; exit}')
    [[ "$name" == "$slug" ]] || err "$rel: name '$name' must match its folder '$slug'"
    # description: plain scalar, or a folded/literal block with indented lines.
    desc=$(printf '%s\n' "$fm" | awk '
      /^description:/{f=1; sub(/^description:[[:space:]]*[>|]?[-+]?[[:space:]]*/,""); printf "%s", $0; next}
      f && /^[^[:space:]]/{exit}
      f{gsub(/^[[:space:]]+/,""); printf " %s", $0}')
    desc="${desc#"${desc%%[![:space:]]*}"}"
    dlen=$(printf '%s' "$desc" | wc -m | tr -d ' ')
    [[ "$dlen" -gt 0 ]] || err "$rel: description is missing or empty"
    [[ "$dlen" -le 1024 ]] || err "$rel: description has $dlen characters (max 1024)"
    link="$dir/.claude/skills/$slug"
    if [[ ! -L "$link" ]]; then
      err ".claude/skills/$slug must be a symlink to ../../.agents/skills/$slug"
    elif [[ "$(readlink "$link")" != "../../.agents/skills/$slug" ]]; then
      err ".claude/skills/$slug points to '$(readlink "$link")' (expected ../../.agents/skills/$slug)"
    fi
  done
fi

# Every tracked entry under .claude/skills is a symlink to an existing skill:
# real content there is a second source that drifts, and a dangling link is a
# skill Claude Code never loads.
if git -C "$dir" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  while read -r mode _ _ path; do
    [[ -n "${mode:-}" ]] || continue
    if [[ "$mode" != "120000" ]]; then
      err "$path: tracked content under .claude/skills must be a symlink into .agents/skills"
    elif [[ ! -f "$dir/$path/SKILL.md" ]]; then
      err "$path: symlink does not resolve to a skill (no SKILL.md behind it)"
    fi
  done < <(git -C "$dir" ls-files -s -- .claude/skills)
fi

# Work plans (.agents/plans/, create-plan skill) are scratch for one task and
# are never versioned: a tracked plan drifts from the code at once.
if git -C "$dir" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  plan=$(git -C "$dir" ls-files -- .agents/plans | head -1)
  [[ -z "$plan" ]] || err "$plan: work plans are never versioned; untrack .agents/plans/ and add it to .gitignore"
fi

[[ "$fail" -eq 0 ]] && echo "OK: $dir complies with the AI harness gate"
exit "$fail"
