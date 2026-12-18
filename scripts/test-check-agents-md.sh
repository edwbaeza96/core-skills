#!/usr/bin/env bash
# Rule tests of packages/core/.apm/skills/agents-md/scripts/check-agents-md.sh:
# every check must fail on its violation (red) and the compliant fixture must
# pass (green). A broken check looks the same as a check everybody follows.
# Usage: bash scripts/test-check-agents-md.sh   Exit 0 = all cases behave.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
check="$root/packages/core/.apm/skills/agents-md/scripts/check-agents-md.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0
n=0

# Compliant fixture: a git repo with one local skill.
fixture() {
  local d="$work/case$n"
  mkdir -p "$d/.agents/skills/demo" "$d/.claude/skills"
  printf '# demo\n\n## Propósito\n\nDemo.\n' > "$d/AGENTS.md"
  printf '@AGENTS.md\n' > "$d/CLAUDE.md"
  printf '@AGENTS.md\n' > "$d/GEMINI.md"
  printf -- '---\nname: demo\ndescription: >-\n  Folded description\n  on two lines.\n---\n\nBody.\n' > "$d/.agents/skills/demo/SKILL.md"
  ln -s ../../.agents/skills/demo "$d/.claude/skills/demo"
  git -C "$d" init -q
  git -C "$d" add -A
  printf '%s' "$d"
}

# expect <green|red> <name> <mutation run inside the fixture> [expected FAIL text]
expect() {
  local want="$1" name="$2" mutation="$3" text="${4:-}" d out rc
  n=$((n + 1))
  d="$(fixture)"
  (cd "$d" && eval "$mutation" && git add -A > /dev/null 2>&1)
  out="$(bash "$check" "$d" 2>&1)"
  rc=$?
  if [[ "$want" == green && "$rc" -eq 0 ]] || [[ "$want" == red && "$rc" -ne 0 && "$out" == *"$text"* ]]; then
    echo "PASS: $want $name"
  else
    echo "FAIL: $want $name (exit $rc)"
    printf '%s\n' "$out" | sed 's/^/    /'
    failures=$((failures + 1))
  fi
}

expect green "compliant repo" ":"
expect green "PROJECT.md mentioned in code, not imported" "printf 'Lee \`PROJECT.md\` §2, nunca \`@PROJECT.md\`.\n' >> AGENTS.md" ""
expect green "AGENTS.md longer than 500 lines (audit, not gate)" "seq 600 >> AGENTS.md"
expect green "no local skills" "rm -rf .agents .claude"

expect red "AGENTS.md missing" "rm AGENTS.md" "AGENTS.md missing"
expect red "CLAUDE.md missing" "rm CLAUDE.md" "CLAUDE.md missing"
expect red "GEMINI.md with extra content" "printf '@AGENTS.md\nMore.\n' > GEMINI.md" "GEMINI.md must contain exactly"
expect red "CLAUDE.md as symlink" "rm CLAUDE.md && ln -s AGENTS.md CLAUDE.md" "CLAUDE.md is a symlink"
expect red "AGENTS.md imports PROJECT.md" "touch PROJECT.md && printf '\n@PROJECT.md\n' >> AGENTS.md" "imports PROJECT.md"
expect red "frontmatter not on line 1" "sed -i.bak '1s/^/\n/' .agents/skills/demo/SKILL.md && rm .agents/skills/demo/SKILL.md.bak" "frontmatter must open on line 1"
expect red "frontmatter never closed" "printf -- '---\nname: demo\ndescription: x\n' > .agents/skills/demo/SKILL.md" "frontmatter must open on line 1"
expect red "name differs from folder" "sed -i.bak 's/^name: demo/name: other/' .agents/skills/demo/SKILL.md && rm .agents/skills/demo/SKILL.md.bak" "must match its folder"
expect red "description missing" "printf -- '---\nname: demo\n---\n' > .agents/skills/demo/SKILL.md" "description is missing"
expect red "description over 1024 chars" "printf -- '---\nname: demo\ndescription: %s\n---\n' \"\$(printf 'a%.0s' \$(seq 1030))\" > .agents/skills/demo/SKILL.md" "max 1024"
expect red "skill without its symlink" "rm .claude/skills/demo && git rm -q --cached .claude/skills/demo" "must be a symlink to"
expect red "symlink with a wrong target" "rm .claude/skills/demo && ln -s ../../../elsewhere/demo .claude/skills/demo" "points to"
expect red "real content under .claude/skills" "mkdir -p .claude/skills/copy && cp .agents/skills/demo/SKILL.md .claude/skills/copy/" "must be a symlink into .agents/skills"
expect red "dangling symlink under .claude/skills" "ln -s ../../.agents/skills/gone .claude/skills/gone" "does not resolve to a skill"

expect green "untracked, ignored work plan" "mkdir -p .agents/plans/2026-12-18-demo && printf 'plan\\n' > .agents/plans/2026-12-18-demo/plan.md && printf '.agents/plans/\\n' > .gitignore"
expect red "versioned work plan" "mkdir -p .agents/plans/2026-12-18-demo && printf 'plan\\n' > .agents/plans/2026-12-18-demo/plan.md" "work plans are never versioned"

echo "test-check-agents-md: $n cases, $failures failure(s)"
[[ "$failures" -eq 0 ]]
