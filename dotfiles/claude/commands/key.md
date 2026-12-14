---
description: Switch Claude OAuth account (/key <name>; /key none stops using all keys; /key alone lists them)
argument-hint: [name]
allowed-tools: Bash(~/.config/claude/helpers/claude-key.sh:*)
---
!`~/.config/claude/helpers/claude-key.sh "$ARGUMENTS"`

Repeat the output above exactly. If it starts with "switched to", add one line:
"Type /exit — claude relaunches on this account and continues this conversation." Do nothing else.
