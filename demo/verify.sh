#!/bin/sh
# Check the demo folder after the rename: the four matching files were
# renamed with their content intact, the collision was not overwritten, and
# every unrelated file is unchanged. Usage: demo/verify.sh DIR
set -u
cd "${1:?usage: verify.sh DIR}" || exit 2
[ -f .clam-demo-fixture ] || { echo "not a demo fixture: $1" >&2; exit 2; }
fail=0
expect() { # path content
    if [ ! -f "$1" ]; then echo "MISSING  $1"; fail=1
    elif [ "$(cat "$1")" != "$2" ]; then echo "CHANGED  $1"; fail=1
    else echo "ok       $1"; fi
}
gone() { if [ -e "$1" ]; then echo "STILL    $1"; fail=1; else echo "ok gone  $1"; fi; }

echo "# renamed"
expect "meeting-notes-2026-01-05.txt" "Kickoff: agree on Q1 goals."
expect "2026/Q1 Planning/meeting-notes-2026-02-11.txt" "Budget review."
expect "2026/Q2/Team Sync/meeting-notes-2026-04-20.txt" "Hiring plan."
expect "archive/old stuff/meeting-notes-2025-12-15.txt" "Retro from last year."
gone "Meeting Notes 2026-01-05.txt"
gone "2026/Q1 Planning/Meeting Notes 2026-02-11.txt"
gone "2026/Q2/Team Sync/Meeting Notes 2026-04-20.txt"
gone "archive/old stuff/Meeting Notes 2025-12-15.txt"
echo "# collision left alone"
expect "projects/website/Meeting Notes 2026-03-02.txt" "Launch checklist (original notes)."
expect "projects/website/meeting-notes-2026-03-02.txt" "Already renamed by hand, keep me."
echo "# unrelated, unchanged"
expect "Meeting Notes draft.txt" "Undated draft."
expect "2026/Q1 Planning/Meeting Notes 2026-02-12.md" "Markdown, not .txt."
expect "2026/Q2/Team Meeting Notes 2026-04-21.txt" "Different prefix."
expect "archive/Meeting Notes 2025-11-01 copy.txt" "A copy, not the dated name."
expect "projects/website/README.txt" "Not a meeting."
expect "archive/old stuff/Invoice 2025-12-15.txt" "Invoice."
n=$(find . -type f ! -name .clam-demo-fixture | wc -l)
if [ "$n" -eq 12 ]; then echo "ok       12 files, none added or lost"; else echo "COUNT    $n files, expected 12"; fail=1; fi
[ $fail -eq 0 ] && echo "PASS" || echo "FAIL"
exit $fail
