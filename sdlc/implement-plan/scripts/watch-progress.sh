#!/usr/bin/env bash
# Watch an implement-plan progress log during a wave.
#
# Prints one line per milestone that needs attention (a task line whose step
# is fixing, waiting or blocked) as it is appended, followed by every task's
# current step; and, when nothing has been printed for QUIET seconds, one
# heartbeat line with every task's current step (skipped when nothing changed
# since the last one, for up to 3 x QUIET). `done` is not printed: the
# subagent's own report says that. Orchestrator (`orch`) lines and routine
# steps are never printed.
#
# Usage: watch-progress.sh <progress.log> [quiet-seconds, default 180]
#        watch-progress.sh --now <progress.log>   (print the current steps once)
# Run the first form under the host's event watch (Claude Code: Monitor); it
# runs until stopped.
set -u
if [[ ${1:-} == --now ]]; then now_only=1; shift; else now_only=0; fi
log="${1:?usage: watch-progress.sh [--now] <progress.log> [quiet-seconds]}"
quiet="${2:-180}"
tick=$(( quiet < 15 ? quiet : 15 ))
touch "$log"

milestone='^[0-9]{2}:[0-9]{2} T[0-9.]+ (fixing|waiting|blocked):'

# Each task's latest line since the last `orch wave` line, in task order:
# "T1 coding: <detail> (12:44) · T2 …"
snapshot() {
  awk '$2 == "orch" && $3 == "wave" { split("", last) }
       $2 ~ /^T[0-9.]+$/ { d = $0; sub(/^[^ ]+ [^ ]+ /, "", d); last[$2] = d " (" $1 ")" }
       END { for (t in last) print substr(t, 2) "\t" t " " last[t] }' "$log" |
    sort -n | cut -f2- | paste -sd '|' - | sed 's/|/ · /g'
}

if (( now_only )); then snapshot; exit 0; fi

# Stopping the watch must not leave the tail or the loop behind.
trap 'pkill -P $$ 2>/dev/null' EXIT
trap 'exit 143' TERM INT HUP

last=$(date +%s)
said=0
prev=
tail -n0 -F "$log" 2>/dev/null | while :; do
  if IFS= read -r -t "$tick" line; then
    if [[ $line =~ $milestone ]]; then
      prev=$(snapshot)
      echo "$line — now: $prev"
      last=$(date +%s)
      said=$last
    fi
  fi
  now=$(date +%s)
  if (( now - last >= quiet )); then
    snap=$(snapshot)
    # A heartbeat that repeats the last one is noise; repeat it only after
    # three quiet periods, so a stuck task still shows up.
    if [[ $snap != "$prev" ]] || (( now - said >= 3 * quiet )); then
      echo "heartbeat $(date +%H:%M) — $snap"
      prev=$snap
      said=$now
    fi
    last=$now
  fi
done &
wait $!
