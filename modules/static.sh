#!/usr/bin/env bash

#
# Static file serving module for bash-web-server-ng
#

# Source required libraries
source "lib/http.sh"
source "lib/utils.sh"

# mime_type: Determines the MIME type of a file.
# This version is more extensible as it can be easily modified to read from a mime.types file.
mime_type() {
    local f=$1
    local bname=${f##*/}
    local ext=${bname##*.}
    [[ $bname == "$ext" ]] && ext=""

    # TODO: Implement reading from config/mime.types for more flexibility.
    case "$ext" in
        html|htm) echo 'text/html';;
        jpeg|jpg) echo 'image/jpeg';;
        png) echo 'image/png';;
        txt) echo 'text/plain';;
        css) echo 'text/css';;
        js) echo 'text/javascript';;
        json) echo 'application/json';;
        *) echo 'application/octet-stream';;
    esac
}

# handle_static_file: Serves a static file to the client.
# It includes ETag and Last-Modified headers for caching.
#
# Usage: handle_static_file <fd> <file_path>
handle_static_file() {
    local fd=$1
    local file_path=$2

    if [[ ! -f "$file_path" ]]; then
        # This should ideally be handled by the router, but as a safeguard:
        # (Code for 404 Not Found would go here)
        return 1
    fi

    # 1. Caching headers
    local last_modified=$(date -r "$file_path" -u '+%a, %d %b %Y %H:%M:%S GMT')
    local etag=$(stat -c "%Y-%s" "$file_path" | sha1sum | cut -d' ' -f1)

    # Check If-None-Match and If-Modified-Since headers
    if [[ "${REQ_HEADERS[if-none-match]}" == "$etag" || "${REQ_HEADERS[if-modified-since]}" == "$last_modified" ]]; then
        printf 'HTTP/1.1 304 Not Modified\r\n' >&"$fd"
        printf 'Connection: close\r\n' >&"$fd"
        printf '\r\n' >&"$fd"
        return 0
    fi

    # 2. Serve the file
    local mime=$(mime_type "$file_path")
    local size=$(stat -c%s "$file_path")

    printf 'HTTP/1.1 200 OK\r\n' >&"$fd"
    printf 'Content-Type: %s\r\n' "$mime" >&"$fd"
    printf 'Content-Length: %s\r\n' "$size" >&"$fd"
    printf 'Last-Modified: %s\r\n' "$last_modified" >&"$fd"
    printf 'ETag: "%s"\r\n' "$etag" >&"$fd"
    printf 'Connection: close\r\n' >&"$fd"
    # TODO: Add support for Range requests for partial content.
    printf '\r\n' >&"$fd"

    # Use cat for simplicity and performance. 'tee' from the original is also fine.
    cat "$file_path" >&"$fd"

    return 0
}
