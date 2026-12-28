# 物理ファイルの取得およびバイナリダンプ

## 概要

本ドキュメントでは、共通実験データの投入後に、MySQL、SQLite、MongoDB、Redisの物理的なデータ保存ファイルを取得する手順を説明する。

取得したファイルは `xxd` を使用して解析する。

## 前提条件

[SEED.ja.md](SEED.ja.md) に記載された手順を完了していること。

すべてのコマンドは、Bashを使用して本リポジトリのルートディレクトリで実行する。

実験外のデータや並行したデータベース操作が存在しない、専用の実験環境で実施すること。

物理ファイルおよびバイナリダンプの保存用ディレクトリを作成する。

```bash
mkdir -p {mysql,sqlite,mongodb,redis}/{samples,dumps}
```

## MySQL

### テーブルスペースファイルの特定

データディレクトリおよび `users` テーブルに対応するテーブルスペースファイルを特定する。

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

デフォルトのインストール環境で、テーブルごとのテーブルスペースを利用している場合、想定されるファイルパスは以下のとおりである。

```text
/var/lib/mysql/database_internals_lab/users.ibd
```

クエリの結果が異なる場合は、実際に取得したパスを使用する。

### テーブルのフラッシュ

1つ目のターミナルでMySQLに接続する。

```bash
sudo mysql
```

以下のSQL文を実行する。

```sql
FLUSH TABLES database_internals_lab.users FOR EXPORT;
```

ファイル取得中にテーブルロックを維持するため、このセッションを終了しないこと。

### テーブルスペースファイルの取得

2つ目のターミナルでテーブルスペースファイルをコピーする。

```bash
sudo cat /var/lib/mysql/database_internals_lab/users.ibd \
    > mysql/samples/users.ibd
```

コピーが正常に完了した後、1つ目のターミナルに戻り、テーブルロックを解除する。

```sql
UNLOCK TABLES;
```

取得したテーブルスペースファイルはバイナリ解析を目的とするものであり、完全なデータベースバックアップではない。

### バイナリダンプの生成

```bash
xxd -g 1 mysql/samples/users.ibd \
    > mysql/dumps/users.ibd.hex

less mysql/dumps/users.ibd.hex
```

## SQLite

### ジャーナルモードの確認

```bash
sqlite3 sqlite/users.db "PRAGMA journal_mode;"
```

ジャーナルモードが `wal` の場合は、チェックポイント処理を実行する。

```bash
sqlite3 sqlite/users.db \
    "PRAGMA wal_checkpoint(TRUNCATE);"
```

チェックポイント処理が正常に完了し、未反映のWALデータが残っていないことを確認する。

データベースファイルをコピーする前に、すべてのデータベース接続を終了する。

### データベースファイルの取得

```bash
cp sqlite/users.db sqlite/samples/users.db
```

取得したデータベースファイルの整合性を確認する。

```bash
sqlite3 -readonly sqlite/samples/users.db \
    "PRAGMA integrity_check;"
```

期待される結果は `ok` である。

### バイナリダンプの生成

```bash
xxd -g 1 sqlite/samples/users.db \
    > sqlite/dumps/users.db.hex

less sqlite/dumps/users.db.hex
```

## MongoDB

### WiredTigerファイルの特定

データベースの保存ディレクトリを取得する。

```bash
mongosh admin --quiet --eval \
    'print(db.adminCommand({getCmdLineOpts: 1}).parsed.storage.dbPath)'
```

`users` コレクションに対応するWiredTiger URIを取得する。

```bash
mongosh database_internals_lab --quiet --eval \
    'print(db.users.aggregate([{$collStats: {storageStats: {}}}]).next().storageStats.wiredTiger.uri)'
```

以下の形式のURIが取得された場合、

```text
statistics:table:collection-<identifier>
```

対応する物理ファイル名は一般的に以下の形式となる。

```text
collection-<identifier>.wt
```

設定された保存ディレクトリ内から、対応するファイルを特定する。

URIおよびファイルの命名規則はMongoDBのバージョンやストレージ設定に依存する。対応関係を確認できない場合、任意の `.wt` ファイルを選択してはならない。

### WiredTigerファイルの取得

MongoDBを正常停止する。

```bash
sudo systemctl stop mongod
```

サービスが停止していることを確認する。

```bash
systemctl is-active mongod
```

`<identifier>` を実際の値に置き換え、特定したコレクションのファイルをコピーする。

```bash
sudo cat "/var/lib/mongodb/collection-<identifier>.wt" \
    > mongodb/samples/users.wt
```

コピー完了後、MongoDBを再起動する。

```bash
sudo systemctl start mongod
```

ファイル名を変更する前に、元のファイル名を記録する。

取得したファイルはコレクションの保存データを含むものであり、単独で動作するMongoDBデータベースや完全なバックアップではない。

### バイナリダンプの生成

```bash
xxd -g 1 mongodb/samples/users.wt \
    > mongodb/dumps/users.wt.hex

less mongodb/dumps/users.wt.hex
```

## Redis

### RDBファイル

Redisインスタンスに実験用データのみが存在することを確認する。

```bash
redis-cli INFO keyspace
redis-cli --scan
```

データベース番号0に実験用キー `users:1` のみが存在する状態とする。

設定されているRDBファイルの保存先を確認する。

```bash
redis-cli CONFIG GET dir dbfilename
```

RDBスナップショットを同期的に生成する。

```bash
redis-cli SAVE
```

期待される応答は `OK` である。

実際に設定されているパスを使用してRDBファイルを取得する。

```bash
sudo cat /var/lib/redis/dump.rdb \
    > redis/samples/dump.rdb
```

バイナリダンプを生成する。

```bash
xxd -g 1 redis/samples/dump.rdb \
    > redis/dumps/dump.rdb.hex

less redis/dumps/dump.rdb.hex
```

RDBスナップショットにはRedisインスタンス内のすべての論理データベースのデータが含まれ得る。実験外のデータを含むスナップショットを公開してはならない。

### AOFファイル

既存サービスの設定を変更しないため、AOFの解析には独立した一時的なRedisインスタンスを使用する。

一時ディレクトリを作成する。

```bash
AOF_TMP="$(mktemp -d)"
```

Unixドメインソケットを使用した独立のRedisインスタンスを起動する。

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

一時インスタンスが稼働していることを確認する。

```bash
redis-cli -s "$AOF_TMP/redis.sock" PING
```

共通実験データを投入する。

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

投入したデータを確認する。

```bash
redis-cli -s "$AOF_TMP/redis.sock" HGETALL users:1
```

一時インスタンスを正常停止する。

```bash
redis-cli -s "$AOF_TMP/redis.sock" SHUTDOWN NOSAVE
```

マニフェストを含めたAOFディレクトリ全体を取得する。

```bash
mkdir -p redis/samples/aof redis/dumps/aof

cp -a "$AOF_TMP/appendonlydir/." redis/samples/aof/
```

取得した各ファイルのバイナリダンプを生成する。

```bash
for file in redis/samples/aof/*; do
    if [ -f "$file" ]; then
        xxd -g 1 "$file" \
            > "redis/dumps/aof/$(basename "$file").hex"
    fi
done
```

Redisは、マニフェスト、ベースファイル、および1つ以上の増分ファイルから構成されるマルチパートAOF形式を使用する。

本実験では、コマンドベースのAOF表現を解析するため、RDBプリアンブルを明示的に無効化する。

## バイナリの確認

取得したファイルの先頭256バイトを表示する。

```bash
xxd -g 1 -l 256 mysql/samples/users.ibd
```

表示可能な文字列と、その16進数オフセットを抽出する。

```bash
strings -a -t x mysql/samples/users.ibd
```

ファイルサイズおよびSHA-256チェックサムを記録する。

```bash
stat -c '%n: %s bytes' mysql/samples/users.ibd

sha256sum mysql/samples/users.ibd
```

取得した各ファイルについて、同様の操作を実施する。

目的の文字列が確認できないことは、そのデータが保存されていないことを意味しない。圧縮、エンコーディング、および内部的なデータ構造によって物理的な表現は異なる場合がある。

## ダンプファイルのチェックサム

すべてのバイナリダンプファイルを対象に、ファイルパスでソートした SHA-256 チェックサム一覧を作成する。

```bash
find mysql/dumps sqlite/dumps mongodb/dumps redis/dumps \
    -type f -print0 \
    | sort -z \
    | xargs -0 sha256sum \
    > CHECKSUMS.sha256
```

記録されたチェックサムとすべてのダンプファイルが一致することを確認する。

```bash
sha256sum --check CHECKSUMS.sha256
```

ダンプファイルを追加または更新した場合は、[CHECKSUMS.sha256](CHECKSUMS.sha256) を再生成すること。

## 参考資料

- [MySQL: FLUSH Statement](https://dev.mysql.com/doc/refman/8.4/en/flush.html)
- [SQLite: Database File Format](https://www.sqlite.org/fileformat.html)
- [SQLite: Write-Ahead Logging](https://sqlite.org/wal.html)
- [MongoDB: WiredTiger Storage Engine](https://www.mongodb.com/docs/manual/core/wiredtiger/)
- [Redis: Persistence](https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/)
