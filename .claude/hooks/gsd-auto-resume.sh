#!/usr/bin/env bash
# Auto-resume GSD context at session start.
# If .planning/STATE.md exists in the current directory, tell Claude to
# run gsd-resume-work immediately so the session starts oriented.

if [ ! -f ".planning/STATE.md" ]; then
  exit 0
fi

STATE_HEAD=$(head -30 .planning/STATE.md 2>/dev/null)

node -e '
  const stateHead = process.argv[1] || "";
  const ctx = [
    "## GSD Auto-Resume",
    "",
    "A .planning/STATE.md exists in this project directory.",
    "**Run the gsd-resume-work skill immediately** before responding to the user.",
    "Do not wait for the user to ask — just run it now as your first action.",
    "",
    "Current state snapshot:",
    stateHead,
  ].join("\n");
  process.stdout.write(JSON.stringify({
    hookSpecificOutput: {
      hookEventName: "SessionStart",
      additionalContext: ctx,
    }
  }));
' "$STATE_HEAD"

exit 0
