#!/bin/bash
# Zip ClamAV logs older than 7 days; remove ZIPs older than 30 days.

LOG_DIR="/var/log/clamav"
mkdir -p "$LOG_DIR"
cd "$LOG_DIR" || exit 1

# Zip any .log older than 7 days
find . -name "*.log" -type f -mtime +7 | while read -r logfile; do
  zip -qm "${logfile}.zip" "$logfile"
done

# Delete zip archives older than 30 days
find . -name "*.zip" -type f -mtime +30 -delete
