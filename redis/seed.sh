#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_FILE="$ROOT/data/users.json"

ID="$(jq -er '.id' "$DATA_FILE")"
NAME="$(jq -er '.name' "$DATA_FILE")"
EMAIL="$(jq -er '.email' "$DATA_FILE")"
PASSWORD="$(jq -er '.password' "$DATA_FILE")"
CREATED_AT="$(jq -er '.created_at' "$DATA_FILE")"
UPDATED_AT="$(jq -er '.updated_at' "$DATA_FILE")"

KEY="users:$ID"

redis-cli -e EVAL '
    if redis.call("EXISTS", KEYS[1]) == 1 then
        return redis.error_reply("User key already exists")
    end

    return redis.call("HSET", KEYS[1], unpack(ARGV))
' 1 "$KEY" \
    id "$ID" \
    name "$NAME" \
    email "$EMAIL" \
    password "$PASSWORD" \
    created_at "$CREATED_AT" \
    updated_at "$UPDATED_AT"