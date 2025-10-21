#!/usr/bin/env bash

#
# Logging module for bash-web-server-ng
#

# --- Configuration ---
LOG_FILE=""
LOG_LEVEL="INFO" # DEBUG, INFO, WARN, ERROR
ACCESS_LOG_FILE=""

# Log levels
declare -A LOG_LEVELS=([DEBUG]=0 [INFO]=1 [WARN]=2 [ERROR]=3)

# log_init: Initializes the logging module with settings from the config.
# Usage: log_init <log_file> <log_level> <access_log_file>
log_init() {
    LOG_FILE=$1
    LOG_LEVEL=${2:-INFO}
    ACCESS_LOG_FILE=$3

    # Create log files if they don't exist
    touch "$LOG_FILE" "$ACCESS_LOG_FILE"
}

# log_msg: Logs a message with a given log level.
# Usage: log_msg <LEVEL> "My log message"
log_msg() {
    local level=$1
    local message=$2
    local current_level=${LOG_LEVELS[$LOG_LEVEL]}
    local message_level=${LOG_LEVELS[$level]}

    if [[ $message_level -ge $current_level ]]; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') [$level] $message" >> "$LOG_FILE"
    fi
}

# --- Log level helpers ---
log_debug() { log_msg "DEBUG" "$1"; }
log_info() { log_msg "INFO" "$1"; }
log_warn() { log_msg "WARN" "$1"; }
log_error() { log_msg "ERROR" "$1"; }

# log_access: Logs an access request in a format similar to Common Log Format.
# Usage: log_access <remote_host> <method> <path> <status_code> <response_size>
log_access() {
    local remote_host=$1
    local method=$2
    local path=$3
    local status_code=$4
    local response_size=$5
    local user_agent="${REQ_HEADERS[user-agent]:--}" # Assuming REQ_HEADERS is available

    echo "$remote_host - - [$(date '+%d/%b/%Y:%H:%M:%S %z')] \"$method $path\" $status_code $response_size \"$user_agent\"" >> "$ACCESS_LOG_FILE"
}
