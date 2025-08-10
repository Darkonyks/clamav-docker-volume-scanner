#!/bin/bash
# Scan all Docker volumes; if infections found, delete files and keep a central summary log.

SCAN_DIR="/var/lib/docker/volumes"
LOG_DIR="/var/log/clamav"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
SCAN_LOG="$LOG_DIR/docker_volume_scan_${TIMESTAMP}.log"
INFECTED_LOG="$LOG_DIR/infected_files_summary.log"

mkdir -p "$LOG_DIR"

echo "Starting Docker volumes scan at $TIMESTAMP" | tee -a "$SCAN_LOG"
echo "------------------------------------------------------------" >>"$SCAN_LOG"

/usr/bin/clamscan -r "$SCAN_DIR" >>"$SCAN_LOG" 2>&1

if grep -q "Infected files: 0" "$SCAN_LOG"; then
  echo "No infections found." | tee -a "$SCAN_LOG"
else
  echo "Infections detected!" | tee -a "$SCAN_LOG"
  echo "----- $(date '+%Y-%m-%d %H:%M:%S') -----" >>"$INFECTED_LOG"

  # For each FOUND line, first field (before :) is the file path
  grep "FOUND" "$SCAN_LOG" | while IFS=: read -r filepath _; do
    filepath="$(echo "$filepath" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    echo "Malicious file: $filepath" >>"$INFECTED_LOG"

    if [ -f "$filepath" ]; then
      rm -f "$filepath"
      echo "Deleted: $filepath" | tee -a "$SCAN_LOG" >>"$INFECTED_LOG"
    else
      echo "Not found (skip delete): $filepath" | tee -a "$SCAN_LOG" >>"$INFECTED_LOG"
    fi
  done

  echo >>"$INFECTED_LOG"
fi
