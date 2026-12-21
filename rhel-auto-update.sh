#!/bin/bash

LOG_DIR="/var/log/rhel-updates"
LOG_FILE="$LOG_DIR/update_$(date +%Y%m%d_%H%M%S).log"
LOCK_FILE="/var/run/rhel-auto-update.lock"

mkdir -p "$LOG_DIR"

exec 9>"$LOCK_FILE"
flock -n 9 || {
    echo "Another update process is running."
    exit 1
}

exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================"
echo "RHEL Update Started: $(date)"
echo "========================================"

# Check root permission
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Run this script as root."
    exit 1
fi

# Check available updates
echo "Checking for available updates..."

yum check-update
STATUS=$?

if [ "$STATUS" -eq 0 ]; then
    echo "Update already done. No updates required."
    exit 0
elif [ "$STATUS" -ne 100 ]; then
    echo "ERROR: Unable to check updates."
    exit 1
fi

# Perform update
echo "Updates available. Starting yum update..."

yum update -y
UPDATE_STATUS=$?

if [ "$UPDATE_STATUS" -ne 0 ]; then
    echo "ERROR: Yum update failed."
    echo "Reboot cancelled."
    exit 1
fi

echo "Yum update completed successfully."
echo "Rebooting machine..."
sync
sleep 10
/usr/bin/systemctl reboot
