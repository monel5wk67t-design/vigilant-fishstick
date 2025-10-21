#!/usr/bin/env bash

#
# bash-web-server-ng: A modular and robust web server in pure Bash.
#

# --- Default Configuration ---
declare -A CONFIG=(
    [PORT]="8080"
    [ADDRESS]="0.0.0.0"
    [DOCUMENT_ROOT]="."
    [LOG_FILE]="bws-ng.log"
    [LOG_LEVEL]="INFO"
    [ACCESS_LOG]="access.log"
)

# --- Source Libraries and Modules ---
source "lib/utils.sh"
source "lib/http.sh"
source "modules/log.sh"
source "modules/router.sh"
source "modules/api.sh"

# --- Functions ---

# usage: Prints the usage message.
usage() {
    echo "Usage: $0 [-c <config_file>]"
    echo "  -c <config_file>  Path to a configuration file."
    echo "  -h                Show this help message."
}

# parse_config: Reads a configuration file and updates the CONFIG array.
parse_config() {
    local conf_file=$1
    if [[ ! -f "$conf_file" ]]; then
        log_error "Configuration file not found: $conf_file"
        exit 1
    fi
    while IFS='=' read -r key value; do
        # Skip comments and empty lines
        [[ "$key" =~ ^\s*# || -z "$key" ]] && continue
        # Remove quotes and whitespace
        value=$(echo "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e "s/^\([\'\"]\)\(.*\)\1\"")
        CONFIG[$key]=$value
    done < "$conf_file"
}

# main: The main function of the server.
main() {
    local config_file="server.conf"

    # Parse command-line options
    while getopts "hc:" opt; do
        case "$opt" in
            h) usage; exit 0 ;;
            c) config_file=$OPTARG ;;
            *) usage; exit 1 ;;
        esac
    done

    # Load configuration
    if [[ -f "$config_file" ]]; then
        parse_config "$config_file"
    fi

    # Initialize the logger
    log_init "${CONFIG[LOG_FILE]}" "${CONFIG[LOG_LEVEL]}" "${CONFIG[ACCESS_LOG]}"

    echo "Starting bash-web-server-ng..."
    log_info "Starting bash-web-server-ng..."
    echo "Port: ${CONFIG[PORT]}"
    log_info "Port: ${CONFIG[PORT]}"
    echo "Document Root: ${CONFIG[DOCUMENT_ROOT]}"
    log_info "Document Root: ${CONFIG[DOCUMENT_ROOT]}"

    # Change to the document root
    cd "${CONFIG[DOCUMENT_ROOT]}" || { log_error "Cannot cd to ${CONFIG[DOCUMENT_ROOT]}"; exit 1; }

    # --- Main Server Loop ---
    # This uses the 'accept' builtin, which needs to be available.
    # The blueprint mentions exploring 'socat' or 'coproc' for better concurrency.
    # For now, we stick to the original model for simplicity.
    enable accept || { echo "ERROR: Failed to load 'accept' builtin. Is 'bash-builtins' installed?" >&2; log_error "Failed to load 'accept' builtin."; exit 1; }

    echo "Listening on http://${CONFIG[ADDRESS]}:${CONFIG[PORT]}"
    log_info "Listening on ${CONFIG[ADDRESS]}:${CONFIG[PORT]}"
    while true; do
        local fd client_ip
        accept -b "${CONFIG[ADDRESS]}" -v fd -r client_ip "${CONFIG[PORT]}" || { log_error "accept failed"; continue; }

        # Handle the request in a subshell to isolate it.
        (
            declare -A REQ_INFO REQ_HEADERS
            if parse_request "$fd" REQ_INFO REQ_HEADERS; then
                log_access "$client_ip" "${REQ_INFO[method]}" "${REQ_INFO[path]}" "200" "0" # Status and size are placeholders
                if [[ "${REQ_INFO[path]}" == /api/* ]]; then
                    api_handler "$fd" REQ_INFO REQ_HEADERS
                else
                    handle_route "$fd" "." REQ_INFO
                fi
            else
                log_warn "Failed to parse request from $client_ip"
            fi
            exec {fd}>&-
        ) &
    done
}

# --- Start the server ---
main "$@"
