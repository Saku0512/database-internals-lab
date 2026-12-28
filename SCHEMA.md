# Common Experimental Schema

## Overview

This document defines the common logical schema and experimental data used to compare the physical storage formats of MySQL, SQLite, MongoDB, and Redis.

All four database systems store logically equivalent data using their respective native data structures and data types. Differences in physical representation are treated as subjects of investigation rather than eliminated through artificial normalization.

## Logical Schema

The experiments use a standard user management data model named `users`.

| Field | Logical Type | Constraints |
|---|---|---|
| `id` | Signed 32-bit integer | Primary identifier, unique, not null |
| `name` | String | Maximum 256 characters, not null |
| `email` | String | Maximum 256 characters, not null |
| `password` | String | Maximum 256 characters, not null |
| `created_at` | Timestamp | Not null |
| `updated_at` | Timestamp | Not null |

No secondary indexes, foreign keys, or additional unique constraints are explicitly defined.

## Experimental Data

The initial experimental record is defined as follows:

```json
{
  "id": 1,
  "name": "hoge",
  "email": "hoge@test.com",
  "password": "5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8",
  "created_at": "2026-01-01T00:00:00Z",
  "updated_at": "2026-01-01T00:00:00Z"
}
```

The `password` field contains the lowercase hexadecimal representation of the SHA-256 hash of the string `password`.

The hash can be reproduced using the following command:

```bash
printf '%s' 'password' | sha256sum
```

This hashing method is used exclusively for reproducible experiments and is not intended for production password storage.

## Data Type Mapping

| Field | MySQL | SQLite | MongoDB | Redis |
|---|---|---|---|---|
| `id` | INT | INTEGER | BSON Int32 | String |
| `name` | VARCHAR(256) | TEXT | BSON String | String |
| `email` | VARCHAR(256) | TEXT | BSON String | String |
| `password` | VARCHAR(256) | TEXT | BSON String | String |
| `created_at` | TIMESTAMP | TEXT | BSON Date | String |
| `updated_at` | TIMESTAMP | TEXT | BSON Date | String |

The logical data types do not necessarily correspond directly to the physical storage types or constraints enforced by each database system.

## Database-Specific Representation

### MySQL

- Storage engine: InnoDB
- Database: `database_internals_lab`
- Table: `users`
- Character set: UTF-8 (`utf8mb4`)
- Primary key: `id`
- Session time zone: UTC

### SQLite

- Database file: `users.db`
- Table: `users`
- Primary key: `id`
- Table mode: STRICT
- Timestamp representation: ISO 8601 text in UTC

The `INTEGER PRIMARY KEY` column is an alias for the ROWID. Its integer range is not restricted to the signed 32-bit range by default.

### MongoDB

- Storage engine: WiredTiger
- Database: `database_internals_lab`
- Collection: `users`
- Primary identifier: `_id`
- Schema validation: JSON Schema

The logical `id` field is mapped to the BSON `_id` field and stored as a BSON Int32 value.

Timestamp fields are stored as BSON Date values.

### Redis

- Data structure: Hash
- Key naming convention: `users:<id>`
- Example key: `users:1`
- Persistence formats: RDB and AOF
- Timestamp representation: ISO 8601 text in UTC

All six logical fields are stored in the hash, including the `id` field.

Redis does not enforce the common logical schema. Field types, length constraints, and identifier consistency are maintained by the experimental procedure.

## Common Experimental Conditions

- All database systems use logically equivalent records.
- All textual input uses UTF-8 encoding.
- All timestamps represent UTC.
- Timestamp values are explicitly specified rather than generated automatically.
- No secondary indexes are explicitly created.
- No additional records are included in the initial dataset.
- Database-specific physical representations are preserved.
- The actual database versions and storage configurations are recorded separately for each experiment.