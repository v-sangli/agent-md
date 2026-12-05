#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
ROOT_DIR="$(cd "$ROOT_DIR" && pwd)"

payload="$(cat || true)"
session_id="manual"
if [ -n "$payload" ] && command -v jq >/dev/null 2>&1; then
  session_id="$(printf '%s' "$payload" | jq -r '.session_id // "manual"' 2>/dev/null || printf 'manual')"
fi

agent_docs_status="$(bash "$ROOT_DIR/.claude/skills/agent-docs/scripts/agent_docs.sh" check 2>&1 || true)"

cat <<EOF
STATE REINJECTION
SESSION_ID: $session_id

RULE SOURCES:
- CLAUDE.md (Conventions) is the canonical short runtime contract.
- .claude/policy/OPERATING_SPEC.md explains design rationale and acceptance criteria.

AGENT DOCS: workspace facts in ~/.agent-docs/; CLAUDE.md imports its index.
- $agent_docs_status

POINTERS:
- A code change in a repo starts with the dev-flow skill.
- Use tmux-control when work needs visible shell execution.
- Learned or were given a workspace fact? Record it with the agent-docs skill.
- Need sudo/root? FIRST option is always tmux-control root-request (user-owned
  session + \`sudo -i\` in the pane). Never \`sudo tmux\`; never opaque sudo.
- Stop every tmux session you started when its work is done:
  tmux_control.sh stop --session NAME (or cleanup for all of yours).
- Use bash .claude/verify_setup.sh after harness changes.
EOF

# prov status (ADR 0011): installed once per machine by .claude-workflow/install_prov.sh,
# which writes the pointer file read here.
pointer="${PROV_POINTER:-$HOME/.config/prov/install.toml}"
echo
if [ -f "$pointer" ]; then
  while IFS=' =' read -r key value; do
    value="${value#*\"}"; value="${value%\"}"
    case "$key" in
      ref) prov_ref="$value" ;;
      commit) prov_commit="$value" ;;
      home) prov_home="$value" ;;
      bin) prov_bin="$value" ;;
      skills) prov_skills="$value" ;;
      usage) prov_usage="$value" ;;
    esac
  done <"$pointer"
  echo "PROV: $prov_ref (${prov_commit:0:7}) at $prov_home"
  echo "- CLIs prov, prov-journal in $prov_bin; skills: $prov_skills."
  echo "- Usage: $prov_usage. A run's own env installs prov from $prov_home/packages/prov."
else
  echo "PROV: not installed on this machine (no $pointer)."
  echo "- To install, propose to the user: bash .claude-workflow/install_prov.sh <release tag>"
fi
dir="$ROOT_DIR"
while [ ! -f "$dir/prov.toml" ] && [ "$dir" != "/" ]; do
  dir="${dir%/*}"; [ -n "$dir" ] || dir="/"
done
if [ -f "$dir/prov.toml" ]; then
  echo "- This workspace is a prov project (prov.toml at $dir): resolve any ID or alias with"
  echo "  prov show / trace / uses before assuming anything about it; cite IDs, never paths."
  if [ -d "$dir/journal" ]; then
    echo "- Journal: $dir/journal, the default home for docs; read its NOW.md before starting work."
  else
    echo "- No journal yet: run prov-journal init in $dir."
  fi
fi
