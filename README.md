# GeoSec Hardening Pack (Docker-friendly)

Automation scripts to harden a Linux host that runs Docker and GeoNode-like stacks. You’ll get:
- audit file-change notifications via email,
- periodic malware scans (whole system + Docker volumes),
- auto-cleanup of infected files in volumes,
- lightweight process watchdog,
- log rotation/archival.

## Prerequisites

- Ubuntu/Debian host with `sudo` (run scripts as root or via sudo)
- Docker installed (for the volumes scanner)
- Email delivery configured (local MTA or forward root mail)

Install base packages:
```bash
sudo apt update
sudo apt install -y auditd mailutils clamav clamav-daemon
sudo systemctl enable --now clamav-freshclam || true
```

## Scripts

### 1) `scripts/file_monitor.sh`
Configures `auditd` to watch `/var` (write + attribute changes) and sends mail to `root` on changes.
```bash
sudo ./scripts/file_monitor.sh
sudo chmode +x file_monitor.sh
```
> Tip: forward root mail to your inbox:
```bash
echo "your.address@example.com" | sudo tee /root/.forward
```

### 2) `scripts/clamav_scan.sh`
Full-system ClamAV scan with logging (excludes `/proc`, `/sys`, `/run`, `/dev` to avoid noise).
```bash
sudo ./scripts/clamav_scan.sh
sudo chmode +x clamav_scan.sh
```
Logs: `/var/log/clamav/clamav_fullscan_YYYYMMDD_HHMMSS.log`

### 3) `scripts/scan_docker_volumes.sh`
Scans **all Docker volumes** under `/var/lib/docker/volumes`. If malware is found, each infected file is **deleted**, and a central summary is kept in:
```
/var/log/clamav/infected_files_summary.log
```
Run:
```bash
sudo ./scripts/scan_docker_volumes.sh
sudo chmode +x scan_docker_volumes.sh
```

### 4) `scripts/zip_old_logs.sh`
Archives old logs and prunes old archives:
- Zip any `.log` older than 7 days
- Delete any `.zip` older than 30 days
```bash
sudo ./scripts/zip_old_logs.sh
sudo chmode +x zip_old_logs.sh
```

### 5) `scripts/healthkill.sh`
Watchdog that kills CPU/MEM runaway processes **except whitelisted** ones and emails a summary for long-running whitelisted processes.
- Thresholds:
  - `THRESHOLD_CPU=90` (%)
  - `THRESHOLD_MEM=20` (%)
  - `LONG_RUNNING_HOURS=3` (hours)
- Whitelist regex: `eset|clamscan|aide`
```bash
sudo ./scripts/healthkill.sh
sudo chmode +x healthkill.sh
```

## Cron automation

Edit the **root** crontab:
```bash
sudo crontab -e
```

Recommended schedule:
```
# rkhunter example (if you use it)
0 1 * * * /usr/sbin/rkhunter --cronjob --report-warnings-only

# auditd setup (idempotent; safe to re-run daily or trigger on demand)
0 2 * * * /usr/local/bin/file_monitor.sh

# daily system-wide ClamAV scan
0 2 * * * /usr/local/bin/clamav_scan.sh

# scan Docker volumes (delete infected files + maintain a summary)
0 0 * * * /usr/local/bin/scan_docker_volumes.sh

# archive old logs and prune old zips
30 0 * * * /usr/local/bin/zip_old_logs.sh

# watchdog for long-running whitelisted processes
15 0 * * * /usr/local/bin/healthkill.sh
```

## Install scripts system-wide

```bash
sudo install -m 0755 scripts/* /usr/local/bin/
```

## Repository structure

```
geosec-hardening-eng/
├─ scripts/
│  ├─ file_monitor.sh
│  ├─ clamav_scan.sh
│  ├─ scan_docker_volumes.sh
│  ├─ zip_old_logs.sh
│  └─ healthkill.sh
├─ logs/
│  └─ .gitkeep
├─ docs/
├─ LICENSE
└─ README.md
```

## Push to GitHub

```bash
cd geosec-hardening-eng
git init
git add .
git commit -m "Initial commit: security automation scripts (English)"
git branch -M main
git remote add origin git@github.com:YOUR_USERNAME/geosec-hardening-eng.git
git push -u origin main
```
