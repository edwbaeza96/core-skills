#!/usr/bin/env bash
# Local verification: proves that core-skills validates, packs cleanly and
# deploys every skill across Claude Code, Codex, OpenCode and Antigravity via APM.
# Never touches the user's real ~/.apm or harness directories.
# Usage: bash scripts/check-agents.sh
# Exit 0 = all checks passed, 1 = at least one failed.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0
tmp_dirs=()

cleanup() { [[ ${#tmp_dirs[@]} -eq 0 ]] || rm -rf "${tmp_dirs[@]}"; }
trap cleanup EXIT
new_tmp() { local d; d="$(mktemp -d)"; tmp_dirs+=("$d"); printf -v "$1" '%s' "$d"; }
pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }
skip() { echo "SKIP: $*"; }

skills=()
while IFS= read -r f; do
  skills+=("$(basename "$(dirname "$f")")")
done < <(find "$root/packages" -mindepth 5 -maxdepth 5 -path '*/.apm/skills/*/SKILL.md' | sort)

packages=()
while IFS= read -r d; do
  packages+=("$(basename "$d")")
done < <(find "$root/packages" -mindepth 1 -maxdepth 1 -type d | sort)

echo "repo: ${#packages[@]} packages (${packages[*]}), ${#skills[@]} skills"

if ! command -v apm > /dev/null 2>&1; then
  fail "apm is not installed (brew install apm)"
  echo "check-agents: $failures failure(s)"
  exit 1
fi

# (a) Marketplace resolution, lockstep version check, and generated-catalog drift check.
if out="$(cd "$root" && apm marketplace check 2>&1)"; then
  pass "apm marketplace check"
else
  printf '%s\n' "$out"
  fail "apm marketplace check"
fi

if out="$(cd "$root" && apm pack --check-versions --check-clean 2>&1)"; then
  pass "apm pack --check-versions --check-clean"
else
  printf '%s\n' "$out"
  fail "apm pack --check-versions --check-clean"
fi

# (b) Isolated user-scope install (-g) across claude, codex, opencode, antigravity.
new_tmp fake_home
mkdir -p "$fake_home/.apm"
{
  cat <<'YAML'
name: check-agents-user
version: 1.0.0
targets:
  - claude
  - codex
  - opencode
  - antigravity
dependencies:
  apm:
YAML
  for p in "${packages[@]}"; do
    printf '    - path: %s/packages/%s\n' "$root" "$p"
  done
} > "$fake_home/.apm/apm.yml"

if out="$(HOME="$fake_home" APM_HOME="$fake_home/.apm" apm install -g 2>&1)"; then
  pass "apm install -g (claude, codex, opencode, antigravity)"
else
  printf '%s\n' "$out"
  fail "apm install -g"
fi

for target_dir in \
  "$fake_home/.claude/skills" \
  "$fake_home/.agents/skills" \
  "$fake_home/.gemini/config/skills"; do
  missing=()
  for s in "${skills[@]}"; do
    [[ -f "$target_dir/$s/SKILL.md" ]] || missing+=("$s")
  done
  rel_dir="${target_dir#"$fake_home"/}"
  if [[ ${#missing[@]} -eq 0 ]]; then
    pass "$rel_dir: ${#skills[@]}/${#skills[@]} skills deployed"
  else
    fail "$rel_dir: missing ${missing[*]}"
  fi
done

if out="$(cd "$fake_home/.apm" && HOME="$fake_home" APM_HOME="$fake_home/.apm" apm audit 2>&1)"; then
  pass "apm audit (user scope: no drift, no hidden Unicode)"
else
  printf '%s\n' "$out"
  fail "apm audit (user scope)"
fi

echo "check-agents: $failures failure(s)"
[[ "$failures" -eq 0 ]]
