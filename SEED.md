# Database Initialization and Data Seeding

## Overview

This document describes how to initialize the database schemas, insert the common experimental data, and verify the inserted records in MySQL, SQLite, MongoDB, and Redis.

All data seeding operations use [data/users.json](data/users.json) as the common input.

For the logical schema and experimental conditions, see [SCHEMA.md](SCHEMA.md).

## Prerequisites

Complete the installation procedure described in [INSTALL.md](INSTALL.md).

Install `jq`, which is required by the Redis data seeding script:

```bash
sudo apt update
sudo apt install -y jq
```

Start the database services:

```bash
sudo systemctl start mysql mongod redis-server
```

Verify that all three services are active:

```bash
systemctl is-active mysql mongod redis-server
```

SQLite does not require a database service.

All subsequent commands must be executed from the root directory of this repository.

The initialization and seeding procedures assume a fresh experimental environment. They do not delete or overwrite existing experimental records.

## MySQL

### Initialize the Schema

Create the database and the `users` table:

```bash
sudo mysql < mysql/schema.sql
```

### Insert Experimental Data

Execute the data seeding script:

```bash
bash mysql/seed.sh
```

The script reads the common JSON file, converts its content into a hexadecimal representation, and uses MySQL JSON functions to extract the individual field values.

Timestamp strings are converted into MySQL TIMESTAMP values using UTC.

### Verify the Inserted Data

```bash
sudo mysql database_internals_lab -e \
    "SET time_zone = '+00:00'; SELECT * FROM users;"
```

Verify the number of records:

```bash
sudo mysql database_internals_lab -e \
    "SELECT COUNT(*) FROM users;"
```

The expected record count is `1`.

## SQLite

### Initialize the Schema

Create the database file and the `users` table:

```bash
sqlite3 -bail sqlite/users.db < sqlite/schema.sql
```

The database file is created at `sqlite/users.db`.

### Insert Experimental Data

Execute the data seeding SQL file:

```bash
sqlite3 -bail sqlite/users.db < sqlite/seed.sql
```

The SQL file reads the common JSON file using the SQLite CLI `readfile()` function and extracts the individual field values using `json_extract()`.

Timestamp values are stored as ISO 8601 text in UTC.

### Verify the Inserted Data

```bash
sqlite3 -header -column sqlite/users.db \
    "SELECT * FROM users;"
```

Verify the number of records:

```bash
sqlite3 sqlite/users.db \
    "SELECT COUNT(*) FROM users;"
```

The expected record count is `1`.

## MongoDB

### Initialize the Schema

Create the `users` collection with JSON Schema validation:

```bash
mongosh --file mongodb/schema.js
```

### Insert Experimental Data

Execute the data seeding script:

```bash
mongosh --file mongodb/seed.js
```

The script reads the common JSON file and constructs a BSON document.

The logical `id` field is mapped to `_id` and converted into a BSON Int32 value. Timestamp fields are converted into BSON Date values.

### Verify the Inserted Data

```bash
mongosh database_internals_lab --quiet \
    --eval 'db.users.find().toArray()'
```

Verify the number of documents:

```bash
mongosh database_internals_lab --quiet \
    --eval 'db.users.countDocuments({})'
```

The expected document count is `1`.

## Redis

### Initialize the Schema

Redis does not require schema initialization.

The data is stored as a Hash under the key `users:1` in the default logical database (database 0).

For the logical data structure, see [redis/README.md](redis/README.md).

### Insert Experimental Data

Execute the data seeding script:

```bash
bash redis/seed.sh
```

The script reads the common JSON file using `jq` and inserts the individual fields into a Redis Hash.

A Lua script atomically checks whether the target key already exists before inserting the data, preventing accidental overwrites.

### Verify the Inserted Data

Retrieve all fields and values:

```bash
redis-cli HGETALL users:1
```

Verify the data type:

```bash
redis-cli TYPE users:1
```

Expected result:

```text
hash
```

Verify the number of fields:

```bash
redis-cli HLEN users:1
```

Expected result:

```text
6
```

Verify that the key has no expiration time:

```bash
redis-cli TTL users:1
```

Expected result:

```text
-1
```

## Expected Experimental Data

All four database systems must contain the following logically equivalent record:

| Field | Expected Value |
|---|---|
| `id` | `1` |
| `name` | `hoge` |
| `email` | `hoge@test.com` |
| `password` | `5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8` |
| `created_at` | `2026-01-01T00:00:00Z` |
| `updated_at` | `2026-01-01T00:00:00Z` |

Display formats may differ between database systems.

For example, MySQL displays timestamps using its SQL datetime format, MongoDB represents the identifier as `_id`, and Redis represents field values as strings.

These differences do not necessarily indicate differences in the logical values.

## Experiment Scope

This procedure verifies the logical insertion of experimental data.

It does not guarantee that all inserted data has already been written to its final physical storage location.

Checkpointing, flushing, persistence, physical file acquisition, and binary analysis are handled separately in subsequent experiments.