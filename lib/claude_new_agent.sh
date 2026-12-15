#!/usr/bin/env bash
# Claude discovers project skills at startup. Wait for /exit before launching
# the project session: a nested interactive Claude would compete for the TTY.
set -euo pipefail
handoff="$(mktemp "${TMPDIR:-/tmp}/cn-new-agent.XXXXXXXX")"
trap 'rm -f -- "$handoff"' EXIT
CN_NEW_AGENT_HANDOFF="$handoff" claude "$1"

# No handoff when creation was cancelled, switched to VS Code or failed.
[ -s "$handoff" ] || exit 0
repo="$(cat "$handoff")"
if [[ "$repo" != /* || "$repo" == *$'\n'* ]] || ! cd -P -- "$repo" ||
   [ ! -d .git ] || ! git rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
   [ ! -f .claude/skills/start/SKILL.md ]; then
  echo "cn-new-agent: expected a cloned Git repository with .claude/skills/start/SKILL.md. Open the agent folder manually." >&2
  exit 1
fi
rm -f -- "$handoff"
trap - EXIT
unset CN_NEW_AGENT_HERE CN_NEW_AGENT_HANDOFF
printf 'cn-new-agent: starting Claude Code in %s with /start\n' "$PWD"
exec claude "/start The agent already exists. Workforce is optional: let cn-sandbox up choose the identity and verify with cn-sandbox status. Do not require CODENOW_WORKFORCE_URL."
