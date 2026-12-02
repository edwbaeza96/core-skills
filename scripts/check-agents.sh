#!/usr/bin/env bash
# Local-only (not for CI): proves that the marketplace's skills load in the
# coding agents installed on this machine. Each agent that is not installed is
# skipped. Never touches the user's agent configuration: Codex runs with a
# throwaway CODEX_HOME and npx skills only lists (no install).
# Usage: bash scripts/check-agents.sh
# Env: CODEX_BIN (default: codex on PATH), SKILLS_CLI (default: skills@1.10.0).
# Exit 0 = every installed agent passed, 1 = at least one failed.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skills_cli="${SKILLS_CLI:-skills@1.10.0}"
failures=0
tmp_dirs=()

cleanup() { [[ ${#tmp_dirs[@]} -eq 0 ]] || rm -rf "${tmp_dirs[@]}"; }
trap cleanup EXIT
# Sets the named variable to a new temp dir that is removed on exit.
new_tmp() { local d; d="$(mktemp -d)"; tmp_dirs+=("$d"); printf -v "$1" '%s' "$d"; }
pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }
skip() { echo "SKIP: $*"; }

# "<plugin>:<skill>" for every plugins/<plugin>/skills/<skill>/SKILL.md.
entries=()
while IFS= read -r f; do
  skill="$(basename "$(dirname "$f")")"
  plugin="$(basename "$(dirname "$(dirname "$(dirname "$f")")")")"
  entries+=("$plugin:$skill")
done < <(find "$root/plugins" -mindepth 4 -maxdepth 4 -path '*/skills/*/SKILL.md' | sort)
plugins=()
while IFS= read -r p; do plugins+=("$p"); done < <(
  python3 -I -c 'import json, sys; [print(p["name"]) for p in json.load(open(sys.argv[1]))["plugins"]]' \
    "$root/.claude-plugin/marketplace.json"
)
marketplace="$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["name"])' \
  "$root/.claude-plugin/marketplace.json")"
echo "repo: ${#plugins[@]} plugins (${plugins[*]}), ${#entries[@]} skills"

# (a) Claude Code: official validator for the marketplace, then for each plugin,
# whose report lists the skills it provides as <plugin>:<skill>. Missing
# frontmatter is only a warning there, so it is treated as a failure here.
if command -v claude > /dev/null 2>&1; then
  if out="$(claude plugin validate "$root" 2>&1)"; then
    pass "claude plugin validate . ($(printf '%s\n' "$out" | tail -1))"
  else
    printf '%s\n' "$out"
    fail "claude plugin validate ."
  fi
  provided=""
  for p in "${plugins[@]}"; do
    if out="$(claude plugin validate "$root/plugins/$p" 2>&1)" && ! grep -q 'frontmatter:' <<< "$out"; then
      provided+="$(grep -oE 'skills: [a-z0-9-]+:[a-z0-9-]+' <<< "$out")"$'\n'
    else
      printf '%s\n' "$out"
      fail "claude plugin validate plugins/$p"
    fi
  done
  missing=()
  for e in "${entries[@]}"; do
    grep -qxF "skills: $e" <<< "$provided" || missing+=("$e")
  done
  if [[ ${#missing[@]} -eq 0 ]]; then
    pass "claude plugin validate plugins/*: ${#entries[@]}/${#entries[@]} skills provided"
  else
    fail "claude plugin validate plugins/*: not provided: ${missing[*]}"
  fi
else
  skip "claude not installed"
fi

# (b) Codex: install every plugin into an isolated CODEX_HOME and check that each
# skill reaches the model prompt as <plugin>:<skill>.
codex_bin="${CODEX_BIN:-$(command -v codex || true)}"
if [[ -n "$codex_bin" && -x "$codex_bin" ]]; then
  new_tmp codex_home
  new_tmp empty_dir
  log="$codex_home/install.log"
  ok=1
  CODEX_HOME="$codex_home" "$codex_bin" plugin marketplace add "$root" > "$log" 2>&1 || ok=0
  for p in "${plugins[@]}"; do
    CODEX_HOME="$codex_home" "$codex_bin" plugin add "$p@$marketplace" >> "$log" 2>&1 || ok=0
  done
  if [[ "$ok" -eq 0 ]]; then
    cat "$log"
    fail "codex plugin install"
  else
    prompt="$(cd "$empty_dir" && CODEX_HOME="$codex_home" "$codex_bin" debug prompt-input "hola" 2> /dev/null)"
    missing=()
    for e in "${entries[@]}"; do
      grep -qF "$e" <<< "$prompt" || missing+=("$e")
    done
    if [[ ${#missing[@]} -eq 0 ]]; then
      pass "codex $(CODEX_HOME="$codex_home" "$codex_bin" --version 2> /dev/null): ${#entries[@]}/${#entries[@]} skills in the prompt"
    else
      fail "codex: missing from the prompt: ${missing[*]}"
    fi
  fi
else
  skip "codex not installed"
fi

# (c) npx skills (installer used for Antigravity and OpenCode): every skill must
# be discovered. Telemetry is disabled so the private repo path is not reported.
if command -v npx > /dev/null 2>&1; then
  new_tmp empty_dir
  if out="$(cd "$empty_dir" && DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 \
    npx --yes "$skills_cli" add "$root" --list 2>&1)"; then
    plain="$(printf '%s\n' "$out" | sed $'s/\x1b\\[[0-9;]*m//g')"
    missing=()
    for e in "${entries[@]}"; do
      s="${e#*:}"
      grep -qE "^[^[:alnum:]]*${s}[[:space:]]*\$" <<< "$plain" || missing+=("$s")
    done
    if [[ ${#missing[@]} -eq 0 ]]; then
      pass "npx $skills_cli add --list: ${#entries[@]}/${#entries[@]} skills listed"
    else
      fail "npx $skills_cli add --list: missing ${missing[*]}"
    fi
  else
    printf '%s\n' "$out"
    fail "npx $skills_cli add --list"
  fi
else
  skip "npx not installed"
fi

echo "check-agents: $failures failure(s)"
[[ "$failures" -eq 0 ]]
