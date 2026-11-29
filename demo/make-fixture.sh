#!/bin/sh
# Build the disposable folder used by the rename demo.
# Usage: demo/make-fixture.sh DIR
# DIR must not exist yet, or must be a folder this script made before
# (it holds a .clam-demo-fixture marker); anything else is refused.
set -eu
dir=${1:?usage: make-fixture.sh DIR}
if [ -e "$dir" ]; then
    [ -f "$dir/.clam-demo-fixture" ] || { echo "refusing: $dir exists and is not a demo fixture" >&2; exit 1; }
    rm -rf "$dir"
fi
mkdir -p "$dir"
cd "$dir"
: > .clam-demo-fixture

mkdir -p "2026/Q1 Planning" "2026/Q2/Team Sync" "archive/old stuff" "projects/website"

# Should be renamed.
echo "Kickoff: agree on Q1 goals."    > "Meeting Notes 2026-01-05.txt"
echo "Budget review."                 > "2026/Q1 Planning/Meeting Notes 2026-02-11.txt"
echo "Hiring plan."                   > "2026/Q2/Team Sync/Meeting Notes 2026-04-20.txt"
echo "Retro from last year."          > "archive/old stuff/Meeting Notes 2025-12-15.txt"

# Collision: the target name already exists with other content, so this
# one must be left alone (no overwrite).
echo "Launch checklist (original notes)." > "projects/website/Meeting Notes 2026-03-02.txt"
echo "Already renamed by hand, keep me."  > "projects/website/meeting-notes-2026-03-02.txt"

# Should not be touched: similar names that do not match the pattern.
echo "Undated draft."           > "Meeting Notes draft.txt"
echo "Markdown, not .txt."      > "2026/Q1 Planning/Meeting Notes 2026-02-12.md"
echo "Different prefix."        > "2026/Q2/Team Meeting Notes 2026-04-21.txt"
echo "A copy, not the dated name." > "archive/Meeting Notes 2025-11-01 copy.txt"
echo "Not a meeting."           > "projects/website/README.txt"
echo "Invoice."                 > "archive/old stuff/Invoice 2025-12-15.txt"
echo "fixture built in $PWD"
