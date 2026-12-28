# Physical File Acquisition and Binary Dump

## Overview

This document describes how to acquire the physical storage files of MySQL, SQLite, MongoDB, and Redis after inserting the common experimental data.

The acquired files are examined using `xxd`.

## Prerequisites

Complete the procedures described in [SEED.md](SEED.md).

All commands must be executed from the root directory of this repository using Bash.

Perform these procedures only in a dedicated experimental environment without concurrent database operations or unrelated data.

Create the directories for physical files and binary dumps:

```bash
mkdir -p {mysql,sqlite,mongodb,redis}/{samples,dumps}
```

## MySQL

### Identify the Tablespace File

Identify the data directory and the tablespace file associated with the `users` table:

```bash
sudo mysql -e "
SELECT @@datadir, @@innodb_file_per_table;

SELECT t.NAME, d.PATH
FROM INFORMATION_SCHEMA.INNODB_TABLESPACES AS t
JOIN INFORMATION_SCHEMA.INNODB_DATAFILES AS d
    ON t.SPACE = d.SPACE
WHERE t.NAME = 'database_internals_lab/users';
"
```

With the default installation and a file-per-table tablespace, the expected file path is:

```text
/var/lib/mysql/database_internals_lab/users.ibd
```

Use the actual path returned by the query if it differs.

### Flush the Table

Open a MySQL session in the first terminal:

```bash
sudo mysql
```

Execute:

```sql
FLUSH TABLES database_internals_lab.users FOR EXPORT;
```

Keep this session open to maintain the table lock during file acquisition.

### Acquire the Tablespace File

In a second terminal, copy the tablespace file:

```bash
sudo cat /var/lib/mysql/database_internals_lab/users.ibd \
    > mysql/samples/users.ibd
```

After the copy succeeds, return to the first terminal and release the table lock:

```sql
UNLOCK TABLES;
```

The acquired tablespace file is intended for binary analysis, not as a complete database backup.

### Generate the Binary Dump

```bash
xxd -g 1 mysql/samples/users.ibd \
    > mysql/dumps/users.ibd.hex

less mysql/dumps/users.ibd.hex
```

## SQLite

### Check the Journal Mode

```bash
sqlite3 sqlite/users.db "PRAGMA journal_mode;"
```

If the journal mode is `wal`, execute a checkpoint:

```bash
sqlite3 sqlite/users.db \
    "PRAGMA wal_checkpoint(TRUNCATE);"
```

Verify that the checkpoint succeeds and that no uncheckpointed WAL data remains.

Close all database connections before copying the database file.

### Acquire the Database File

```bash
cp sqlite/users.db sqlite/samples/users.db
```

Verify the integrity of the acquired database:

```bash
sqlite3 -readonly sqlite/samples/users.db \
    "PRAGMA integrity_check;"
```

The expected result is `ok`.

### Generate the Binary Dump

```bash
xxd -g 1 sqlite/samples/users.db \
    > sqlite/dumps/users.db.hex

less sqlite/dumps/users.db.hex
```

## MongoDB

### Identify the WiredTiger File

Obtain the database storage directory:

```bash
mongosh admin --quiet --eval \
    'print(db.adminCommand({getCmdLineOpts: 1}).parsed.storage.dbPath)'
```

Obtain the WiredTiger URI associated with the `users` collection:

```bash
mongosh database_internals_lab --quiet --eval \
    'print(db.users.aggregate([{$collStats: {storageStats: {}}}]).next().storageStats.wiredTiger.uri)'
```

For a URI in the following form:

```text
statistics:table:collection-<identifier>
```

The corresponding physical file is generally named:

```text
collection-<identifier>.wt
```

Identify this file within the configured storage directory.

The URI and file naming convention depend on the MongoDB version and storage configuration. Do not select an arbitrary `.wt` file if the mapping cannot be confirmed.

### Acquire the WiredTiger File

Stop MongoDB normally:

```bash
sudo systemctl stop mongod
```

Verify that the service is inactive:

```bash
systemctl is-active mongod
```

Copy the identified collection file, replacing `<identifier>` with its actual value:

```bash
sudo cat "/var/lib/mongodb/collection-<identifier>.wt" \
    > mongodb/samples/users.wt
```

Restart MongoDB after the copy:

```bash
sudo systemctl start mongod
```

Record the original file name before renaming it.

The acquired file contains the collection storage data. It is not a standalone MongoDB database or a complete backup.

### Generate the Binary Dump

```bash
xxd -g 1 mongodb/samples/users.wt \
    > mongodb/dumps/users.wt.hex

less mongodb/dumps/users.wt.hex
```

## Redis

### RDB File

Verify that the Redis instance contains only the experimental data:

```bash
redis-cli INFO keyspace
redis-cli --scan
```

The instance must contain only the experimental key `users:1` in database 0.

Identify the configured RDB file path:

```bash
redis-cli CONFIG GET dir dbfilename
```

Synchronously generate an RDB snapshot:

```bash
redis-cli SAVE
```

The expected response is `OK`.

Copy the generated RDB file using the actual configured path:

```bash
sudo cat /var/lib/redis/dump.rdb \
    > redis/samples/dump.rdb
```

Generate the binary dump:

```bash
xxd -g 1 redis/samples/dump.rdb \
    > redis/dumps/dump.rdb.hex

less redis/dumps/dump.rdb.hex
```

An RDB snapshot may contain data from all logical databases in the Redis instance. Do not publish a snapshot containing unrelated data.

### AOF Files

AOF persistence is examined using a separate temporary Redis instance to avoid modifying the configuration of the existing service.

Create a temporary directory:

```bash
AOF_TMP="$(mktemp -d)"
```

Start an isolated Redis instance using a Unix domain socket:

```bash
redis-server \
    --port 0 \
    --unixsocket "$AOF_TMP/redis.sock" \
    --unixsocketperm 700 \
    --dir "$AOF_TMP" \
    --save "" \
    --appendonly yes \
    --appenddirname appendonlydir \
    --appendfilename appendonly.aof \
    --appendfsync always \
    --aof-use-rdb-preamble no \
    --auto-aof-rewrite-percentage 0 \
    --daemonize yes \
    --pidfile "$AOF_TMP/redis.pid" \
    --logfile "$AOF_TMP/redis.log"
```

Verify that the temporary instance is running:

```bash
redis-cli -s "$AOF_TMP/redis.sock" PING
```

Insert the common experimental data:

```bash
redis-cli -s "$AOF_TMP/redis.sock" HSET \
    "users:$(jq -r '.id' data/users.json)" \
    id "$(jq -r '.id' data/users.json)" \
    name "$(jq -r '.name' data/users.json)" \
    email "$(jq -r '.email' data/users.json)" \
    password "$(jq -r '.password' data/users.json)" \
    created_at "$(jq -r '.created_at' data/users.json)" \
    updated_at "$(jq -r '.updated_at' data/users.json)"
```

Verify the inserted data:

```bash
redis-cli -s "$AOF_TMP/redis.sock" HGETALL users:1
```

Stop the temporary instance normally:

```bash
redis-cli -s "$AOF_TMP/redis.sock" SHUTDOWN NOSAVE
```

Acquire the complete AOF directory, including the manifest:

```bash
mkdir -p redis/samples/aof redis/dumps/aof

cp -a "$AOF_TMP/appendonlydir/." redis/samples/aof/
```

Generate a binary dump for each acquired file:

```bash
for file in redis/samples/aof/*; do
    if [ -f "$file" ]; then
        xxd -g 1 "$file" \
            > "redis/dumps/aof/$(basename "$file").hex"
    fi
done
```

Redis uses a multipart AOF format consisting of a manifest, a base file, and one or more incremental files.

The RDB preamble is explicitly disabled in this experiment to examine the command-based AOF representation.

## Binary Inspection

Display the first 256 bytes of an acquired file:

```bash
xxd -g 1 -l 256 mysql/samples/users.ibd
```

Extract printable strings together with their hexadecimal offsets:

```bash
strings -a -t x mysql/samples/users.ibd
```

Record the file size and SHA-256 checksum:

```bash
stat -c '%n: %s bytes' mysql/samples/users.ibd

sha256sum mysql/samples/users.ibd
```

Repeat these operations for each acquired file.

The absence of a recognizable string does not imply that the corresponding data is missing. Compression, encoding, and internal storage structures may affect its physical representation.

## Dump Checksums

Generate a sorted SHA-256 checksum list for all binary dump files:

```bash
find mysql/dumps sqlite/dumps mongodb/dumps redis/dumps \
    -type f -print0 \
    | sort -z \
    | xargs -0 sha256sum \
    > CHECKSUMS.sha256
```

Verify every dump file against the recorded checksums:

```bash
sha256sum --check CHECKSUMS.sha256
```

Regenerate [CHECKSUMS.sha256](CHECKSUMS.sha256) whenever a dump file is added or updated.

## References

- [MySQL: FLUSH Statement](https://dev.mysql.com/doc/refman/8.4/en/flush.html)
- [SQLite: Database File Format](https://www.sqlite.org/fileformat.html)
- [SQLite: Write-Ahead Logging](https://sqlite.org/wal.html)
- [MongoDB: WiredTiger Storage Engine](https://www.mongodb.com/docs/manual/core/wiredtiger/)
- [Redis: Persistence](https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/)
