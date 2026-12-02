#!/usr/bin/env bash
set -uo pipefail

DISK_WARNING=80
DISK_CRITICAL=90

RAM_WARNING=80
RAM_CRITICAL=90

LOAD_WARNING=1.0
LOAD_CRITICAL=2.0

REPORT_DIR="$(dirname "$0")/reports"
TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
mkdir -p "$REPORT_DIR"
REPORT_FILE="$REPORT_DIR/health-$TIMESTAMP.log"

OK=0
WARNING=0
CRITICAL=0
status="UNKNOWN"

log() {
    echo "$*" | tee -a "$REPORT_FILE"
}

check_status() {
    local value="$1"
    local warning="$2"
    local critical="$3"

    if awk -v v="$value" -v c="$critical" 'BEGIN {exit !(v >= c)}'; then
        status="CRITICAL"
        ((CRITICAL+=1))
    elif awk -v v="$value" -v w="$warning" 'BEGIN {exit !(v >= w)}'; then
        status="WARNING"
        ((WARNING+=1))
    else
        status="OK"
        ((OK+=1))
    fi
}

log "======================================"
log "             VPS HEALTH CHECK"
log "======================================"
log "Date: $(date)"
log "Hostname: $(hostname)"
log "OS: $(. /etc/os-release && echo "$PRETTY_NAME")"
log ""

# CPU
log "===== CPU ====="

CPU_COUNT="$(nproc)"
LOAD="$(awk '{print $1}' /proc/loadavg)"
LOAD_PER_CPU="$(awk -v l="$LOAD" -v c="$CPU_COUNT" \
    'BEGIN { printf "%.2f", l / c }')"

log "CPU cores: $CPU_COUNT"
log "Load average (1m): $LOAD"
log "Load per CPU: $LOAD_PER_CPU"

check_status "$LOAD_PER_CPU" "$LOAD_WARNING" "$LOAD_CRITICAL"
CPU_STATUS="$status"
log "Status: $CPU_STATUS"
log ""

# MEMORY
log "===== MEMORY ====="

RAM_TOTAL="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
RAM_AVAILABLE="$(awk '/MemAvailable/ {print $2}' /proc/meminfo)"

RAM_USED_PERCENT="$(awk -v t="$RAM_TOTAL" -v a="$RAM_AVAILABLE" \
    'BEGIN { printf "%.2f", (t-a)/t*100 }')"

RAM_AVAILABLE_HUMAN="$(free -h | awk '/Mem:/ {print $7}')"

log "RAM usage: ${RAM_USED_PERCENT}%"
log "Available RAM: $RAM_AVAILABLE_HUMAN"

check_status "$RAM_USED_PERCENT" "$RAM_WARNING" "$RAM_CRITICAL"
RAM_STATUS="$status"
log "Status: $RAM_STATUS"
log ""

# DISK
log "===== DISK ====="

DISK_USAGE="$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')"

log "Root filesystem usage: ${DISK_USAGE}%"

check_status "$DISK_USAGE" "$DISK_WARNING" "$DISK_CRITICAL"
DISK_STATUS="$status"
log "Status: $DISK_STATUS"
log ""

# SYSTEMD
log "===== SYSTEMD ====="

if grep -qi microsoft /proc/sys/kernel/osrelease; then
    log "Environment: WSL"
    log "Failed services: check skipped (WSL environment)"
else
    FAILED_SERVICES="$(systemctl --failed --no-legend 2>/dev/null | wc -l)"
    log "Failed services: $FAILED_SERVICES"

    if (( FAILED_SERVICES > 0 )); then
        ((WARNING+=1))
        log "Status: WARNING"
    else
        ((OK+=1))
        log "Status: OK"
    fi
fi

log ""

# DOCKER
log "===== DOCKER ====="

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    DOCKER_VERSION="$(docker version --format '{{.Server.Version}}' 2>/dev/null)"
    CONTAINERS_RUNNING="$(docker ps -q | wc -l)"
    CONTAINERS_STOPPED="$(docker ps -aq | wc -l)"

    log "Docker version: $DOCKER_VERSION"
    log "Running containers: $CONTAINERS_RUNNING"
    log "Total containers: $CONTAINERS_STOPPED"
    ((OK+=1))
    log "Status: OK"
else
    log "Docker: unavailable"
    log "Status: N/A"
fi

log ""

# SUMMARY
log "===== SUMMARY ====="
log "OK: $OK"
log "WARNING: $WARNING"
log "CRITICAL: $CRITICAL"

if (( CRITICAL > 0 )); then
    FINAL_STATUS="CRITICAL"
elif (( WARNING > 0 )); then
    FINAL_STATUS="WARNING"
else
    FINAL_STATUS="OK"
fi

log "FINAL STATUS: $FINAL_STATUS"
log ""
log "Report saved: $REPORT_FILE"
