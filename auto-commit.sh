#!/usr/bin/env bash
# auto-commit.sh — Auto-commit hook for Stop, SubagentStop, and TaskCompleted
#
# Reads hook event JSON from stdin, detects jj or git VCS, checks for
# working-copy changes, builds a commit message from the hook input, and
# commits.  Exits silently when there is nothing to commit or when not in
# a recognised repository.
#
# Supported events:
#   Stop, SubagentStop — use last_assistant_message as commit message
#   TaskCompleted       — use task subject (+ description as body)

set -euo pipefail

INPUT=$(cat)

# ── Guard ────────────────────────────────────────────────────────────────
STOP_ACTIVE=$(echo "$INPUT" | jq -r '.stop_hook_active // false')
if [ "$STOP_ACTIVE" = "true" ]; then
  exit 0
fi

# ── Event & cwd ──────────────────────────────────────────────────────────
EVENT=$(echo "$INPUT" | jq -r '.hook_event_name // "unknown"')
CWD=$(echo "$INPUT"   | jq -r '.cwd // empty')
REPO_DIR="${CWD:-$PWD}"

# ── Detect VCS ──────────────────────────────────────────────────────────
if (cd "$REPO_DIR" && jj root 2>/dev/null 1>/dev/null); then
  VCS="jj"
  REPO_ROOT=$(cd "$REPO_DIR" && jj root 2>/dev/null)
elif (cd "$REPO_DIR" && git rev-parse --git-dir 2>/dev/null 1>/dev/null); then
  VCS="git"
  REPO_ROOT=$(cd "$REPO_DIR" && git rev-parse --show-toplevel 2>/dev/null)
else
  exit 0
fi

# ── Check for changes ────────────────────────────────────────────────────
if [ "$VCS" = "jj" ]; then
  CHANGES=$(cd "$REPO_ROOT" && jj diff --summary 2>/dev/null || true)
elif [ "$VCS" = "git" ]; then
  CHANGES=$(cd "$REPO_ROOT" && git status --porcelain 2>/dev/null || true)
fi

if [ -z "$CHANGES" ]; then
  exit 0
fi

# ── Build commit message ─────────────────────────────────────────────────
case "$EVENT" in
  Stop|SubagentStop)
    MSG=$(echo "$INPUT" | jq -r '.last_assistant_message // empty')
    if [ -z "$MSG" ]; then
      MSG="session stop"
    fi
    ;;
  TaskCompleted)
    SUBJECT=$(echo "$INPUT" | jq -r '.task_subject // empty')
    DESCRIPTION=$(echo "$INPUT" | jq -r '.task_description // empty')

    if [ -n "$SUBJECT" ] && [ -n "$DESCRIPTION" ] && [ "$DESCRIPTION" != "null" ]; then
      MSG="${SUBJECT}

${DESCRIPTION}"
    elif [ -n "$SUBJECT" ]; then
      MSG="$SUBJECT"
    else
      MSG="task completed"
    fi
    ;;
  *)
    exit 0
    ;;
esac

# ── Sanitise paths ────────────────────────────────────────────────────────
MSG=$(echo "$MSG" | awk -v root="$REPO_ROOT" '{gsub(root "/", "./"); gsub(root, "."); print}')

# ── Commit ───────────────────────────────────────────────────────────────
if [ "$VCS" = "jj" ]; then
  (cd "$REPO_ROOT" && jj commit -m "$MSG" 2>/dev/null) || true
elif [ "$VCS" = "git" ]; then
  (cd "$REPO_ROOT" && git add -A 2>/dev/null && git commit -m "$MSG" 2>/dev/null) || true
fi

exit 0
