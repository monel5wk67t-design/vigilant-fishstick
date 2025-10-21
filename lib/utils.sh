#!/usr/bin/env bash

#
# Utility functions for the bash-web-server-ng
#

# html-encode: Encodes a string for safe HTML output.
# This function is simple and reasonably fast for short strings.
html-encode() {
    local s=$1
    s=${s//&/&amp;}
    s=${s//</&lt;}
    s=${s//>/&gt;}
    s=${s//\"/&quot;}
    s=${s//\'/&apos;}
    echo "$s"
}

# urlencode: Encodes a string for use in a URL.
# Note: This pure Bash implementation can be slow for very long strings.
urlencode() {
    local LC_ALL=C
    local string="$1"
    local strlen=${#string}
    local encoded=""
    local pos

    for (( pos=0 ; pos<strlen ; pos++ )); do
        case "${string:$pos:1}" in
            [a-zA-Z0-9.~_-])
                encoded+="${string:$pos:1}"
                ;;
            *)
                printf -v part '%%%02X' "'${string:$pos:1}"
                encoded+="$part"
                ;;
        esac
    done
    echo "$encoded"
}

# urldecode: Decodes a URL-encoded string.
urldecode() {
    local url_encoded="${1//+/ }"
    printf '%b' "${url_encoded//%/\\x}"
}

# normalize-path: A more robust function to sanitize and normalize a URL path.
# It prevents directory traversal attacks (../) and resolves . and .. references.
normalize-path() {
    local path=$1

    # It's critical that the path is URL-decoded before normalization.
    # The main request handler should do this. This function assumes a decoded path.

    # Prepend a slash if it's not there to make processing consistent.
    [[ $path == /* ]] || path="/$path"

    local -a parts
    # Use a subshell to avoid changing IFS for the rest of the script
    parts=($(IFS=/; read -ra parts_arr <<< "$path"; echo "${parts_arr[@]}"))

    local -a out=()
    for part in "${parts[@]}"; do
        case "$part" in
            '' | '.')
                # Ignore empty parts (e.g., /a//b) and current directory references.
                ;;
            '..')
                # Go up one level, but prevent going above the root.
                if [[ ${#out[@]} -gt 0 ]]; then
                    unset 'out[-1]'
                fi
                ;;
            *)
                # A valid directory or file name.
                # For extra security, you could add validation here to ensure 'part'
                # doesn't contain any characters you want to forbid.
                out+=("$part")
                ;;
        esac
    done

    local result="/$(IFS=/; echo "${out[*]}")"
    # If the original path ended with a slash, and the normalized path is not just "/", preserve it.
    if [[ ${#result} -gt 1 && ${path} == */ ]]; then
        result+="/"
    fi
    echo "$result"
}
