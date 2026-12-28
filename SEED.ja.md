# データベースの初期化およびデータ投入

## 概要

本ドキュメントでは、MySQL、SQLite、MongoDB、Redisにおけるスキーマの初期化、共通実験データの投入、および投入結果の確認手順を説明する。

すべてのデータ投入処理は、[data/users.json](data/users.json) を共通の入力データとして使用する。

論理スキーマおよび実験条件については、[SCHEMA.ja.md](SCHEMA.ja.md) を参照すること。

## 前提条件

[INSTALL.ja.md](INSTALL.ja.md) に記載されたインストール手順を完了していること。

Redisのデータ投入スクリプトで必要となる `jq` をインストールする。

```bash
sudo apt update
sudo apt install -y jq
```

データベースサービスを起動する。

```bash
sudo systemctl start mysql mongod redis-server
```

3種類のサービスがすべて稼働していることを確認する。

```bash
systemctl is-active mysql mongod redis-server
```

SQLiteはデータベースサービスの起動を必要としない。

以降のコマンドは、すべて本リポジトリのルートディレクトリで実行する。

初期化およびデータ投入処理は、新規の実験環境を前提とする。既存の実験データを削除または上書きする処理は含まない。

## MySQL

### スキーマの初期化

データベースおよび `users` テーブルを作成する。

```bash
sudo mysql < mysql/schema.sql
```

### 実験データの投入

データ投入スクリプトを実行する。

```bash
bash mysql/seed.sh
```

スクリプトは共通JSONファイルを読み込み、その内容を16進数表現に変換した後、MySQLのJSON関数を使用して各フィールドの値を抽出する。

日時文字列は、UTCのMySQL TIMESTAMP型の値に変換して保存する。

### 投入結果の確認

```bash
sudo mysql database_internals_lab -e \
    "SET time_zone = '+00:00'; SELECT * FROM users;"
```

レコード数を確認する。

```bash
sudo mysql database_internals_lab -e \
    "SELECT COUNT(*) FROM users;"
```

期待されるレコード数は `1` である。

## SQLite

### スキーマの初期化

データベースファイルおよび `users` テーブルを作成する。

```bash
sqlite3 -bail sqlite/users.db < sqlite/schema.sql
```

データベースファイルは `sqlite/users.db` に生成される。

### 実験データの投入

データ投入用SQLファイルを実行する。

```bash
sqlite3 -bail sqlite/users.db < sqlite/seed.sql
```

SQLファイルはSQLite CLIの `readfile()` 関数を使用して共通JSONファイルを読み込み、`json_extract()` 関数によって各フィールドの値を抽出する。

日時はUTCのISO 8601形式の文字列として保存する。

### 投入結果の確認

```bash
sqlite3 -header -column sqlite/users.db \
    "SELECT * FROM users;"
```

レコード数を確認する。

```bash
sqlite3 sqlite/users.db \
    "SELECT COUNT(*) FROM users;"
```

期待されるレコード数は `1` である。

## MongoDB

### スキーマの初期化

JSON Schema Validationを設定した `users` コレクションを作成する。

```bash
mongosh --file mongodb/schema.js
```

### 実験データの投入

データ投入スクリプトを実行する。

```bash
mongosh --file mongodb/seed.js
```

スクリプトは共通JSONファイルを読み込み、BSONドキュメントを構築する。

論理スキーマの `id` フィールドを `_id` に対応させ、BSON Int32型の値に変換する。日時フィールドはBSON Date型の値に変換する。

### 投入結果の確認

```bash
mongosh database_internals_lab --quiet \
    --eval 'db.users.find().toArray()'
```

ドキュメント数を確認する。

```bash
mongosh database_internals_lab --quiet \
    --eval 'db.users.countDocuments({})'
```

期待されるドキュメント数は `1` である。

## Redis

### スキーマの初期化

Redisはスキーマの初期化を必要としない。

データはデフォルトの論理データベース（データベース番号0）において、`users:1` をキーとするHash型のデータ構造に格納する。

論理データ構造については、[redis/README.md](redis/README.md) を参照すること。

### 実験データの投入

データ投入スクリプトを実行する。

```bash
bash redis/seed.sh
```

スクリプトは `jq` を使用して共通JSONファイルを読み込み、各フィールドをRedisのHashに格納する。

意図しない上書きを防止するため、Luaスクリプトを使用して対象キーの存在確認とデータ投入を原子的に実行する。

### 投入結果の確認

すべてのフィールドおよび値を取得する。

```bash
redis-cli HGETALL users:1
```

データ型を確認する。

```bash
redis-cli TYPE users:1
```

期待される結果:

```text
hash
```

フィールド数を確認する。

```bash
redis-cli HLEN users:1
```

期待される結果:

```text
6
```

キーに有効期限が設定されていないことを確認する。

```bash
redis-cli TTL users:1
```

期待される結果:

```text
-1
```

## 期待される実験データ

4種類のDBMSにおいて、以下の論理的に等価なレコードが保存されていることを確認する。

| フィールド | 期待値 |
|---|---|
| `id` | `1` |
| `name` | `hoge` |
| `email` | `hoge@test.com` |
| `password` | `5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8` |
| `created_at` | `2026-01-01T00:00:00Z` |
| `updated_at` | `2026-01-01T00:00:00Z` |

表示形式はDBMSによって異なる場合がある。

例えば、MySQLは日時をSQLの日時形式で表示し、MongoDBは識別子を `_id` として扱い、Redisはフィールドの値を文字列として扱う。

これらの表現上の違いは、必ずしも論理的な値の相違を意味するものではない。

## 実験範囲

本手順では、実験データが論理的に投入されたことを確認する。

ただし、投入されたすべてのデータが最終的な物理保存位置に書き込まれていることを保証するものではない。

チェックポイント処理、フラッシュ処理、永続化、物理ファイルの取得、およびバイナリ解析については、以降の実験で個別に扱う。