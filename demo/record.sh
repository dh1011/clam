#!/usr/bin/env bash
# Start a recorded Bash session with clam loaded, inside a fresh demo
# fixture. Type the demo lines from demo/RUNBOOK.md, then `exit` to stop.
#
# Usage: demo/record.sh OUTDIR
#   OUTDIR/clam-demo   the disposable fixture the session starts in
#   OUTDIR/typescript  the recording; replay with
#   OUTDIR/timing        scriptreplay -T OUTDIR/timing OUTDIR/typescript
#
# Needs OPENAI_API_KEY for the built-in agent, and bin/clam (run `make`).
set -eu
out=${1:?usage: demo/record.sh OUTDIR}
repo=$(cd "$(dirname "$0")/.." && pwd)
[ -x "$repo/bin/clam" ] || { echo "build clam first: make" >&2; exit 1; }
[ -n "${OPENAI_API_KEY-}" ] || { echo "OPENAI_API_KEY is not set" >&2; exit 1; }
mkdir -p "$out"
out=$(cd "$out" && pwd)
"$repo/demo/make-fixture.sh" "$out/clam-demo" >/dev/null

# A clean prompt, clam on, and a fresh conversation for this take.
cat > "$out/demorc" <<EOF
export PATH='$repo/bin':\$PATH
export CLAM_EMOJI=0
export CLAM_DEMO='$repo/demo'
PS1='\[\e[1;34m\]\W\[\e[0m\] \$ '
eval "\$(clam init bash)"
clam reset >/dev/null
cd '$out/clam-demo'
clear
EOF

exec script -q -T "$out/timing" -O "$out/typescript" -c "bash --rcfile '$out/demorc' -i"
