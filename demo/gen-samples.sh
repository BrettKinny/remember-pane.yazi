#!/usr/bin/env bash
# Create the small, tidy sample tree used by the demo recording.
# Generated at record time and gitignored.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/samples"

rm -rf "$ROOT"
mkdir -p "$ROOT/archive" "$ROOT/inbox" "$ROOT/workspace"

cat >"$ROOT/archive/old-notes.txt" <<'EOF'
Old notes from last month.
Nothing to see here anymore.
EOF

cat >"$ROOT/inbox/message.txt" <<'EOF'
Hello!
This file is waiting in the inbox.
EOF

cat >"$ROOT/workspace/about.md" <<'EOF'
# Project notes

Week 42

- tidy the inbox
- finish the demo
- ship it

Hidden panes stay hidden
after restarting yazi.
EOF

cat >"$ROOT/workspace/budget.csv" <<'EOF'
item,amount
coffee,4
notebook,6
EOF

cat >"$ROOT/workspace/ideas.md" <<'EOF'
# Ideas

- smaller panes
- bigger preview
- fewer clicks
EOF

cat >"$ROOT/workspace/notes.txt" <<'EOF'
Remember the little things.
EOF
