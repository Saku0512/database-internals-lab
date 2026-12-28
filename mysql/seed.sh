#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_FILE="$ROOT/data/users.json"

DATA_HEX="$(xxd -p "$DATA_FILE" | tr -d '\n')"

sudo mysql \
    --default-character-set=utf8mb4 \
    --database=database_internals_lab <<SQL

SET time_zone = '+00:00';

SET @record = CONVERT(X'$DATA_HEX' USING utf8mb4);

INSERT INTO users (
    id,
    name,
    email,
    password,
    created_at,
    updated_at
)
VALUES (
    JSON_EXTRACT(@record, '$.id'),
    JSON_UNQUOTE(JSON_EXTRACT(@record, '$.name')),
    JSON_UNQUOTE(JSON_EXTRACT(@record, '$.email')),
    JSON_UNQUOTE(JSON_EXTRACT(@record, '$.password')),
    STR_TO_DATE(
        JSON_UNQUOTE(JSON_EXTRACT(@record, '$.created_at')),
        '%Y-%m-%dT%H:%i:%sZ'
    ),
    STR_TO_DATE(
        JSON_UNQUOTE(JSON_EXTRACT(@record, '$.updated_at')),
        '%Y-%m-%dT%H:%i:%sZ'
    )
);

SQL