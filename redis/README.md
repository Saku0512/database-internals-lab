# Redis Schema

## Overview

Redis represents each user as a Hash stored under a unique key.

Unlike relational database systems, Redis does not require or enforce a predefined schema.

## Key Definition

- Data type: Hash
- Key format: `users:<id>`
- Example key: `users:1`

## Field Definition

| Field | Redis Type | Logical Type |
|---|---|---|
| `id` | String | Signed 32-bit integer |
| `name` | String | String |
| `email` | String | String |
| `password` | String | String |
| `created_at` | String | Timestamp |
| `updated_at` | String | Timestamp |

## Constraints

The following constraints are maintained by the experimental procedure rather than enforced by Redis:

- The key uniquely identifies a user.
- The `id` field matches the identifier in the key.
- All six fields are required.
- The `id` field represents a signed 32-bit integer.
- The `name`, `email`, and `password` fields contain at most 256 characters.
- Timestamp fields use the ISO 8601 format in UTC.
- No expiration time is assigned to the key.

## Persistence

The following Redis persistence formats are examined separately:

- RDB (Redis Database)
- AOF (Append Only File)

Persistence settings and physical storage configurations are defined separately for each experiment.

## Common Schema and Data

- [Common Experimental Schema](../SCHEMA.md)
- [Experimental Data](../data/users.json)