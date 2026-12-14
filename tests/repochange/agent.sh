#!/bin/sh
# The stand-in agent of the repo.patch gate (scripts/test-repo-patch.sh): no model, no network, no key.
#
#     agent.sh <recipe-dir> <log> [agent options...] <bundle>
#
# The last argument is the bundle the driver wrote (`=== FILE <path>` and the file's text); the agent answers by replacing it with the envelope. Call N
# (counted in <log>) saves what it was given (`args.N`, `task.N`, `feedback.N`, `bundle.N` in the recipe directory), exits with the number in
# <recipe-dir>/exit.N when there is one, and otherwise copies <recipe-dir>/reply.N over the bundle (no such file: exit 3).
recipes=$1; log=$2; shift 2
for last; do :; done
echo call >> "$log"
n=$(wc -l < "$log" | tr -d ' ')
echo "$*" > "$recipes/args.$n"
cp "$last.task" "$recipes/task.$n" 2>/dev/null
cp "$last.feedback" "$recipes/feedback.$n" 2>/dev/null
cp "$last" "$recipes/bundle.$n"
# `calls.N`: how many model calls this run makes, each a line of --usage-log, no more than the last --rounds says (3 when it says nothing)
if [ -f "$recipes/calls.$n" ]; then
  use= rounds=3 prev=
  for a in "$@"; do case "$prev" in --usage-log) use=$a ;; --rounds) rounds=$a ;; esac; prev=$a; done
  c=$(cat "$recipes/calls.$n"); [ "$c" -le "$rounds" ] || c=$rounds
  while [ "$c" -gt 0 ]; do echo '{"model":"stand-in"}' >> "$use"; c=$((c - 1)); done
fi
if [ -f "$recipes/exit.$n" ]; then exit "$(cat "$recipes/exit.$n")"; fi
[ -f "$recipes/reply.$n" ] || exit 3
cp "$recipes/reply.$n" "$last"
