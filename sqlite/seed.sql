WITH fixture AS (
    SELECT CAST(readfile('data/users.json') AS TEXT) AS data
)
INSERT INTO users (
    id,
    name,
    email,
    password,
    created_at,
    updated_at
)
SELECT
    json_extract(data, '$.id'),
    json_extract(data, '$.name'),
    json_extract(data, '$.email'),
    json_extract(data, '$.password'),
    json_extract(data, '$.created_at'),
    json_extract(data, '$.updated_at')
FROM fixture;