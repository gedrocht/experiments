# Shared logging, sourced by install.sh and run.sh.
# Each line in logs/<name>.log is: time, level, message.

LOG_DIR="$ROOT/logs"
LOG_FILE="$LOG_DIR/$LOG_NAME.log"

if ! { mkdir -p "$LOG_DIR" && : >>"$LOG_FILE"; } 2>/dev/null; then
    echo "warning: cannot write to $LOG_FILE, so nothing will be logged" >&2
    LOG_FILE=/dev/null
fi

# log LEVEL MESSAGE: write to the log file only
log() {
    printf '%s %-5s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >>"$LOG_FILE"
}

# say MESSAGE: show on the terminal and log
say() {
    echo "$1"
    log INFO "$1"
}

# fail MESSAGE: show as an error and log
fail() {
    echo "error: $1" >&2
    log ERROR "$1"
}
