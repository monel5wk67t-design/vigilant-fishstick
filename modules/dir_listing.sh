#!/usr/bin/env bash

#
# Directory listing module for bash-web-server-ng
#

# Source required libraries
source "lib/utils.sh"

# handle_directory_listing: Generates and serves a directory listing.
#
# Usage: handle_directory_listing <fd> <dir_path> <template_path>
handle_directory_listing() {
    local fd=$1
    local dir_path=$2
    local template_path=$3

    if [[ ! -d "$dir_path" ]]; then
        return 1
    fi

    # 1. Generate the file listing
    local file_list_html=""
    # Add parent directory link
    file_list_html+="<tr><td><a href=\"..\">../</a></td><td>-</td><td>-</td></tr>"

    # Directories first
    for f in "$dir_path"/*/; do
        if [[ -d "$f" ]]; then
            local bname=${f%/} 
            bname=${bname##*/}
            local encoded_bname=$(urlencode "$bname")
            local last_modified=$(date -r "$f" '+%Y-%m-%d %H:%M')
            file_list_html+="<tr><td><a href=\"$encoded_bname/\">📁 $bname/</a></td><td>-</td><td>$last_modified</td></tr>"
        fi
    done

    # Then files
    for f in "$dir_path"/*; do
        if [[ -f "$f" ]]; then
            local bname=${f##*/}
            local encoded_bname=$(urlencode "$bname")
            local size=$(stat -c%s "$f")
            local last_modified=$(date -r "$f" '+%Y-%m-%d %H:%M')
            file_list_html+="<tr><td><a href=\"$encoded_bname\">📄 $bname</a></td><td>$size</td><td>$last_modified</td></tr>"
        fi
    done

    # 2. Read the template
    local template=$(cat "$template_path")

    # 3. Substitute placeholders in the template
    local html=${template//\{\{ .Directory \}\}/$(html-encode "$dir_path")}
    # This is a simple substitution, a real template engine would be more robust
    local tbody_content=$(echo -e "$file_list_html")
    html=${html/\{\{ range .Files \}\}/$tbody_content}
    html=${html//\{\{ end \}\}/}

    # 4. Send the response
    local size=${#html}
    printf 'HTTP/1.1 200 OK\r\n' >&"$fd"
    printf 'Content-Type: text/html; charset=utf-8\r\n' >&"$fd"
    printf 'Content-Length: %s\r\n' "$size" >&"$fd"
    printf 'Connection: close\r\n' >&"$fd"
    printf '\r\n' >&"$fd"
    echo -n "$html" >&"$fd"

    return 0
}
