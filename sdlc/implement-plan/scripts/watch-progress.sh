#!/usr/bin/env bash
# Watch an implement-plan progress log during a wave.
#
# Prints one line per milestone (a task line whose step is done, fixing,
# waiting or blocked) as it is appended, and, when no milestone has been
# printed for QUIET seconds, one heartbeat line with each task's latest step
# (skipped when nothing changed since the last one, for up to 3 x QUIET).
# Orchestrator (`orch`) lines and routine steps are never printed.
#
# Usage: watch-progress.sh <progress.log> [quiet-seconds, default 180]
# Run it under the host's event watch (Claude Code: Monitor); it runs until
# stopped.
set -u
log="${1:?usage: watch-progress.sh <progress.log> [quiet-seconds]}"
quiet="${2:-180}"
tick=$(( quiet < 15 ? quiet : 15 ))
touch "$log"

milestone='^[0-9]{2}:[0-9]{2} T[0-9.]+ (done|fixing|waiting|blocked):'

# Each task's latest line since the last `orch wave` line, in task order:
# "T1 coding: <detail> (12:44) · T2 …"
snapshot() {
  awk '$2 == "orch" && $3 == "wave" { split("", last) }
       $2 ~ /^T[0-9.]+$/ { d = $0; sub(/^[^ ]+ [^ ]+ /, "", d); last[$2] = d " (" $1 ")" }
       END { for (t in last) print substr(t, 2) "\t" t " " last[t] }' "$log" |
    sort -n | cut -f2- | paste -sd '|' - | sed 's/|/ · /g'
}

# Stopping the watch must not leave the tail or the loop behind.
trap 'pkill -P $$ 2>/dev/null' EXIT
trap 'exit 143' TERM INT HUP

last=$(date +%s)
said=0
prev=
tail -n0 -F "$log" 2>/dev/null | while :; do
  if IFS= read -r -t "$tick" line; then
    if [[ $line =~ $milestone ]]; then
      echo "$line"
      last=$(date +%s)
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
