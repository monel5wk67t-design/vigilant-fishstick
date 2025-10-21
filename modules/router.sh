#!/usr/bin/env bash

#
# Main routing module for bash-web-server-ng
#

# Source required modules and libraries
source "lib/utils.sh"
source "modules/static.sh"
source "modules/dir_listing.sh"

# handle_route: The main router. It inspects the request path and calls the
# appropriate handler.
#
# Usage: handle_route <fd> <doc_root> <req_info_array>
handle_route() {
    local fd=$1
    local doc_root=$2
    local -n req_info=$3

    # 1. Sanitize and construct the full path
    local path
    path=$(normalize-path "${req_info[path]}")
    local file_path="$doc_root$path"

    log_info "Routing request for: ${req_info[method]} $path -> $file_path"

    # 2. Basic validation
    if [[ ${req_info[method]} != "GET" && ${req_info[method]} != "HEAD" ]]; then
        # Method Not Allowed
        printf 'HTTP/1.1 405 Method Not Allowed\r\n' >&"$fd"
        printf 'Connection: close\r\n\r\n' >&"$fd"
        log_warn "405 Method Not Allowed: ${req_info[method]}"
        return
    fi

    # 3. Route the request
    if [[ -f "$file_path" ]]; then
        # It's a file, serve it
        handle_static_file "$fd" "$file_path"
    elif [[ -d "$file_path" ]]; then
        # It's a directory
        # First, check for an index file
        local index_file=""
        for index in index.html index.htm; do
            if [[ -f "$file_path/$index" ]]; then
                index_file="$file_path/$index"
                break
            fi
        done

        if [[ -n "$index_file" ]]; then
            handle_static_file "$fd" "$index_file"
        else
            # No index file, so show a directory listing
            # TODO: Add a configuration option to disable this
            handle_directory_listing "$fd" "$file_path" "templates/directory.html"
        fi
    else
        # 404 Not Found
        printf 'HTTP/1.1 404 Not Found\r\n' >&"$fd"
        printf 'Connection: close\r\n\r\n' >&"$fd"
        log_info "404 Not Found: $file_path"
    fi
}
