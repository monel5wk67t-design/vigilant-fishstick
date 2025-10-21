#!/usr/bin/env bash

#
# HTTP request parsing and response functions
#

# parse_request: Reads an HTTP request from a file descriptor and populates
# associative arrays with the request information.
#
# Usage: parse_request <fd> <req_info_array_name> <req_headers_array_name>
#
# This function is designed to be more robust and reusable. It avoids global
# variables by taking the names of the output arrays as arguments.
parse_request() {
    local fd=$1
    local -n req_info=$2
    local -n req_headers=$3

    # Reset the arrays
    req_info=()
    req_headers=()

    local line
    # 1. Read the request line
    if ! read -r -u "$fd" line; then
        # Connection closed or other read error
        return 1
    fi
    line=${line%$'\r'}

    # Parse the request line
    read -r req_info[method] req_info[path] req_info[version] <<< "$line"
    if [[ -z "${req_info[method]}" || -z "${req_info[path]}" || -z "${req_info[version]}" ]]; then
        # Invalid request line
        return 1
    fi

    # 2. Read the headers
    while read -r -u "$fd" line; do
        line=${line%$'\r'}
        # An empty line marks the end of the headers
        if [[ -z "$line" ]]; then
            break
        fi

        local key
        local value
        # Split on the first colon
        key=${line%%:*}
        value=${line#*:}

        # Trim leading whitespace from the value
        value=${value#"${value%%[![:space:]]*} "}

        # Convert header key to lowercase for consistency
        key=${key,,}

        req_headers[$key]=$value
    done

    return 0
}

# read_body: Reads the request body.
# Usage: read_body <fd> <headers_array_name>
read_body() {
    local fd=$1
    local -n req_headers=$2
    local body

    if [[ -n "${req_headers[content-length]}" ]]; then
        local content_length=${req_headers[content-length]}
        read -r -u "$fd" -n "$content_length" body
    fi
    echo "$body"
}

# http_response_json: Sends a JSON response.
# Usage: http_response_json <fd> <json_string>
http_response_json() {
    local fd=$1
    local json_string=$2
    printf 'HTTP/1.1 200 OK\r\n' >&"$fd"
    printf 'Content-Type: application/json\r\n' >&"$fd"
    printf 'Access-Control-Allow-Origin: *\r\n' >&"$fd"
    printf 'Content-Length: %s\r\n' "${#json_string}" >&"$fd"
    printf 'Connection: close\r\n\r\n' >&"$fd"
    printf '%s' "$json_string" >&"$fd"
}

# http_response_created: Sends a 201 Created response.
# Usage: http_response_created <fd> <json_string>
http_response_created() {
    local fd=$1
    local json_string=$2
    printf 'HTTP/1.1 201 Created\r\n' >&"$fd"
    printf 'Content-Type: application/json\r\n' >&"$fd"
    printf 'Access-Control-Allow-Origin: *\r\n' >&"$fd"
    printf 'Content-Length: %s\r\n' "${#json_string}" >&"$fd"
    printf 'Connection: close\r\n\r\n' >&"$fd"
    printf '%s' "$json_string" >&"$fd"
}

# http_response_not_found: Sends a 404 Not Found response.
# Usage: http_response_not_found <fd>
http_response_not_found() {
    local fd=$1
    printf 'HTTP/1.1 404 Not Found\r\n' >&"$fd"
    printf 'Access-Control-Allow-Origin: *\r\n' >&"$fd"
    printf 'Connection: close\r\n\r\n' >&"$fd"
}

# http_response_no_content: Sends a 204 No Content response.
# Usage: http_response_no_content <fd>
http_response_no_content() {
    local fd=$1
    printf 'HTTP/1.1 204 No Content\r\n' >&"$fd"
    printf 'Access-Control-Allow-Origin: *\r\n' >&"$fd"
    printf 'Connection: close\r\n\r\n' >&"$fd"
}