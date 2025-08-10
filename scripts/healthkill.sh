#!/bin/bash
# Kill runaway processes (CPU/MEM) except whitelisted ones,
# and email report for long-running whitelisted processes.

THRESHOLD_CPU=90          # %
THRESHOLD_MEM=20          # %
LONG_RUNNING_HOURS=3      # hours
MAILTO="nedic.darko@geodigit.rs"
LOGFILE="/var/log/healthkill.log"
WHITELIST_REGEX="eset|clamscan|aide"

now="$(date '+%Y-%m-%d %H:%M:%S')"
mkdir -p "$(dirname "$LOGFILE")"

# ps output: PID,COMMAND,CPU%,MEM%,ELAPSED
mailtxt=""

# Convert ELAPSED ([[dd-]hh:]mm:ss) to hours (float)
elapsed_to_hours() {
  local et="$1" d h m s
  IFS='-:' read -r d h m s <<< "$(echo "$et" | awk -F'[-:]' '{print (NF==4)?$1 FS $2 FS $3 FS $4 : (NF==3?"0" FS $1 FS $2 FS $3 : "0:0" FS $1 FS $2)}')"
  [ -z "$h" ] && h=0
  [ -z "$m" ] && m=0
  [ -z "$s" ] && s=0
  awk -v dd="${d:-0}" -v hh="${h:-0}" -v mm="${m:-0}" -v ss="${s:-0}" 'BEGIN{print dd*24+hh+mm/60+ss/3600}'
}

# Iterate processes by CPU desc
while read -r pid comm pcpu pmem etime; do
  [[ "$pid" == "PID" || -z "$pid" ]] && continue

  if [[ "$comm" =~ $WHITELIST_REGEX ]]; then
    hrs=$(elapsed_to_hours "$etime")
    awk_res=$(echo "$hrs > $LONG_RUNNING_HOURS" | bc -l 2>/dev/null)
    if [ "$awk_res" = "1" ]; then
      msg="[$now] Long-running whitelisted process: $comm (PID $pid) running ${hrs}h CPU=${pcpu}% MEM=${pmem}%"
      echo "$msg" >>"$LOGFILE"
      mailtxt+="$msg"$'\n'
    fi
    continue
  fi

  # Kill if above thresholds
  awk_cpu=$(echo "$pcpu > $THRESHOLD_CPU" | bc -l 2>/dev/null)
  awk_mem=$(echo "$pmem > $THRESHOLD_MEM" | bc -l 2>/dev/null)
  if [ "$awk_cpu" = "1" ] || [ "$awk_mem" = "1" ]; then
    msg="[$now] Killing process: $comm (PID $pid) CPU=${pcpu}% MEM=${pmem}% ELAPSED=${etime}"
    echo "$msg" >>"$LOGFILE"
    kill -9 "$pid" 2>/dev/null
  fi
done < <(ps -eo pid=,comm=,%cpu=,%mem=,etime= --sort=-%cpu)

# Email summary for long-running whitelisted processes
if [[ -n "$MAILTO" && -n "$mailtxt" ]] && command -v mail >/dev/null 2>&1; then
  echo "$mailtxt" | mail -s "[ALERT] Long-running whitelisted processes" "$MAILTO"
fi
