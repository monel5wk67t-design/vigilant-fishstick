#!/bin/bash

# Module for handling API requests

source "lib/http.sh"
source "modules/log.sh"

# Function to handle GET /api/products
# Returns a JSON list of all products
handle_get_products() {
    local fd=$1
    log_info "Handling GET /api/products"
    local products_file="data/products.json"
    if [[ -f "$products_file" ]]; then
        http_response_json "$fd" "$(cat "$products_file")"
    else
        http_response_json "$fd" "[]"
    fi
}

# Function to handle POST /api/products
# Creates a new product
handle_post_products() {
    local fd=$1
    local headers_name=$2
    log_info "Handling POST /api/products"
    local products_file="data/products.json"

    local body
    body=$(read_body "$fd" "$headers_name")
    log_info "Request body: $body"

    # Generate a new ID
    local new_id
    new_id=$(date +%s)

    # Add the new product to the products.json file
    local new_product
    new_product=$(echo "$body" | jq --argjson id "$new_id" '. + {id: $id}')
    jq --argjson new_product "$new_product" '. += [$new_product]' "$products_file" > "$products_file.tmp" && mv "$products_file.tmp" "$products_file"

    http_response_created "$fd" "$new_product"
}

# Function to handle PUT /api/products/:id
# Updates an existing product
handle_put_product() {
    local fd=$1
    local headers_name=$2
    local product_id=$3
    log_info "Handling PUT /api/products/$product_id"
    local products_file="data/products.json"

    local body
    body=$(read_body "$fd" "$headers_name")
    log_info "Request body: $body"

    # Update the product in the products.json file
    jq --argjson id "$product_id" --argjson updated_product "$body" \
        'map(if .id == $id then $updated_product + {id: $id} else . end)' \
        "$products_file" > "$products_file.tmp" && mv "$products_file.tmp" "$products_file"

    # Return the updated product
    local updated_product_with_id
    updated_product_with_id=$(jq --argjson id "$product_id" '. + {id: $id}' <<< "$body")
    http_response_json "$fd" "$updated_product_with_id"
}

# Function to handle DELETE /api/products/:id
# Deletes an existing product
handle_delete_product() {
    local fd=$1
    local product_id=$2
    log_info "Handling DELETE /api/products/$product_id"
    local products_file="data/products.json"

    # Delete the product from the products.json file
    jq --argjson id "$product_id" 'map(select(.id != $id))' "$products_file" > "$products_file.tmp" && mv "$products_file.tmp" "$products_file"

    http_response_no_content "$fd"
}

# Main API handler
api_handler() {
    local fd=$1
    local -n req_info=$2
    local -n req_headers=$3

    log_info "API handler called for ${req_info[method]} ${req_info[path]}"

    if [[ "${req_info[method]}" == "GET" && "${req_info[path]}" == "/api/products" ]]; then
        log_info "Routing to handle_get_products"
        handle_get_products "$fd"
    elif [[ "${req_info[method]}" == "POST" && "${req_info[path]}" == "/api/products" ]]; then
        log_info "Routing to handle_post_products"
        handle_post_products "$fd" "$3"
    elif [[ "${req_info[method]}" == "PUT" && "${req_info[path]}" == /api/products/* ]]; then
        local product_id="${req_info[path]##*/}"
        log_info "Routing to handle_put_product for product ID $product_id"
        handle_put_product "$fd" "$3" "$product_id"
    elif [[ "${req_info[method]}" == "DELETE" && "${req_info[path]}" == /api/products/* ]]; then
        local product_id="${req_info[path]##*/}"
        log_info "Routing to handle_delete_product for product ID $product_id"
        handle_delete_product "$fd" "$product_id"
    else
        log_info "No route found for ${req_info[path]}"
        http_response_not_found "$fd"
    fi
}
