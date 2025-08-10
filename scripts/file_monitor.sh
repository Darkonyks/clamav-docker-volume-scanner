#!/bin/bash
# Configure auditd to watch /var and email on changes.

LOG="/var/log/file_monitor_setup.log"
echo "Starting setup: $(date)" | tee -a "$LOG"

# Ensure dependencies (safe to run multiple times)
if ! command -v auditctl >/dev/null 2>&1; then
  echo "Installing auditd and mailutils..." | tee -a "$LOG"
  apt update && apt install -y auditd mailutils >>"$LOG" 2>&1
fi

echo "Enabling & starting auditd..." | tee -a "$LOG"
systemctl enable auditd >>"$LOG" 2>&1
systemctl start auditd  >>"$LOG" 2>&1

# Add rule if missing: watch /var for writes & attribute changes
if ! auditctl -l | grep -qE '^-w /var .* -p .* -k file_modification'; then
  echo "Adding audit rule for /var (permissions: wa)..." | tee -a "$LOG"
  auditctl -w /var -p wa -k file_modification >>"$LOG" 2>&1
else
  echo "Audit rule for /var already present, skipping." | tee -a "$LOG"
fi

# Configure auditd email settings (idempotent)
AUDITCONF="/etc/audit/auditd.conf"
touch "$AUDITCONF"
grep -q '^action_mail_acct' "$AUDITCONF" || echo 'action_mail_acct = root' >>"$AUDITCONF"
grep -q '^log_group'       "$AUDITCONF" || echo 'log_group = adm'         >>"$AUDITCONF"

echo "Restarting auditd..." | tee -a "$LOG"
systemctl restart auditd >>"$LOG" 2>&1

echo "Done. Audit notifications will be mailed to 'root' (forward root if needed)." | tee -a "$LOG"
