#!/bin/bash
set -euo pipefail

#------------- Cinfiguration----------
SERVICE="${1:-nginx}"
PORT="${2:-80}"
DISK_THRESHOLD="${3:-90}"

FAILED=0

# ------- Helper: record a result check result -------------
report(){
	
	if [ $1 == "PASS" ]; then
		echo "[PASS] $2"
	else 
		echo "[FAIL] $2"
		FAILED=$((FAILED + 1))
	fi
}

# ----------- Checks --------
check_service() {
	if systemctl is-active --quiet "$SERVICE"; then
		report "PASS" "Service '$SERVICE' is active"
	else
		report "FAIL" "Service '$SERVICE' is not active"
	fi
}

check_port(){
	if ss -tulpn | grep -q ":$PORT"; then
		report "PASS" "Port $PORT is listening"
	else 
		report "FAIL" "Port $PORT is not listening"
	fi
}

check_disk(){
	local usage 
	usage=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
	if [ "$usage" -lt "$DISK_THRESHOLD" ]; then
		report "PASS" "Disk usage is ${usage}% (threshold ${DISK_THRESHOLD}%)"
	else
		report "FAIL" "Disk usage is ${usage}% (threshold ${DISK_THRESHOLD}%)"
	fi
}

#--------- Run ----
echo "=================================================="
echo "   System Health Check - $(date '+%Y-%m-%d %H:%M')"
echo "=================================================="

check_service
check_port
check_disk

echo "========================"

if [ "$FAILED" -eq 0 ]; then 
	echo "RESULT: PASS (all checks are passed)"
	exit 0
else
	echo "RESULT: FAIL ($FAILED check(s) failed)"
	exit 1
fi