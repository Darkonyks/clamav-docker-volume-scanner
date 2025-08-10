#!/bin/bash
# Full system ClamAV scan with logging.

LOG_DIR="/var/log/clamav"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
SCAN_LOG="$LOG_DIR/clamav_fullscan_${TIMESTAMP}.log"

mkdir -p "$LOG_DIR"

# Update signatures (prefer daemon if available)
if systemctl list-unit-files | grep -q '^clamav-freshclam.service'; then
  systemctl start clamav-freshclam >/dev/null 2>&1 || true
else
  freshclam >/dev/null 2>&1 || true
fi

echo "Starting ClamAV full scan at $(date)" | tee -a "$SCAN_LOG"

# Exclude volatile pseudo FS to reduce noise
clamscan -ri /   --exclude-dir="^/proc"   --exclude-dir="^/sys"   --exclude-dir="^/run"   --exclude-dir="^/dev"   --log="$SCAN_LOG"

INF="$(grep -Eo 'Infected files: [0-9]+' "$SCAN_LOG" | awk '{print $3}')"
[ -z "$INF" ] && INF=0
echo "Finished at $(date). Infected: $INF" | tee -a "$SCAN_LOG"
