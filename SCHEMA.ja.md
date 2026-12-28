# 共通実験スキーマ

## 概要

本ドキュメントでは、MySQL、SQLite、MongoDB、Redisの物理的なデータ保存形式を比較するために使用する共通論理スキーマおよび実験データを定義する。

4種類のDBMSは、それぞれ固有のデータ構造およびデータ型を使用して、論理的に等価なデータを保存する。物理的な表現の違いは、人為的な正規化によって排除するのではなく、解析対象として扱う。

## 論理スキーマ

実験では、一般的なユーザー管理システムを想定した `users` データモデルを使用する。

| フィールド | 論理データ型 | 制約 |
|---|---|---|
| `id` | 32ビット符号付き整数 | 主識別子、一意、NOT NULL |
| `name` | 文字列 | 最大256文字、NOT NULL |
| `email` | 文字列 | 最大256文字、NOT NULL |
| `password` | 文字列 | 最大256文字、NOT NULL |
| `created_at` | 日時 | NOT NULL |
| `updated_at` | 日時 | NOT NULL |

セカンダリインデックス、外部キー、および追加の一意性制約は明示的に定義しない。

## 実験データ

初期実験データを以下のように定義する。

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

`password` フィールドには、文字列 `password` のSHA-256ハッシュ値を小文字の16進数文字列として格納する。

ハッシュ値は、以下のコマンドによって再現できる。

```bash
printf '%s' 'password' | sha256sum
```

このハッシュ化方式は、再現可能な実験データを生成するためだけに使用するものであり、実運用におけるパスワードの保存を目的としたものではない。

## データ型の対応関係

| フィールド | MySQL | SQLite | MongoDB | Redis |
|---|---|---|---|---|
| `id` | INT | INTEGER | BSON Int32 | String |
| `name` | VARCHAR(256) | TEXT | BSON String | String |
| `email` | VARCHAR(256) | TEXT | BSON String | String |
| `password` | VARCHAR(256) | TEXT | BSON String | String |
| `created_at` | TIMESTAMP | TEXT | BSON Date | String |
| `updated_at` | TIMESTAMP | TEXT | BSON Date | String |

論理データ型は、各DBMSの物理的な保存形式や、DBMSによって強制される型制約と必ずしも直接対応するものではない。

## DBMSごとのデータ表現

### MySQL

- ストレージエンジン: InnoDB
- データベース名: `database_internals_lab`
- テーブル名: `users`
- 文字コード: UTF-8 (`utf8mb4`)
- 主キー: `id`
- セッションのタイムゾーン: UTC

### SQLite

- データベースファイル名: `users.db`
- テーブル名: `users`
- 主キー: `id`
- テーブルモード: STRICT
- 日時の表現: UTCのISO 8601形式の文字列

`INTEGER PRIMARY KEY` として定義された列は、ROWIDの別名となる。また、デフォルトでは整数の範囲が32ビット符号付き整数の範囲に制限されない。

### MongoDB

- ストレージエンジン: WiredTiger
- データベース名: `database_internals_lab`
- コレクション名: `users`
- 主識別子: `_id`
- スキーマ検証: JSON Schema

論理スキーマの `id` フィールドをBSONの `_id` フィールドに対応させ、BSON Int32型として保存する。

日時フィールドはBSON Date型として保存する。

### Redis

- データ構造: Hash
- キーの命名規則: `users:<id>`
- キーの例: `users:1`
- 永続化形式: RDBおよびAOF
- 日時の表現: UTCのISO 8601形式の文字列

`id` フィールドを含む6種類の論理フィールドをHashに格納する。

Redisは共通論理スキーマを強制しない。そのため、フィールドの型、文字列長の制約、および識別子の整合性は実験手順によって維持する。

## 共通実験条件

- すべてのDBMSで論理的に等価なレコードを使用する。
- 入力文字列の文字コードはUTF-8とする。
- すべての日時はUTCで表現する。
- 日時は自動生成せず、明示的に指定する。
- セカンダリインデックスは明示的に作成しない。
- 初期実験データには追加のレコードを含めない。
- 各DBMS固有の物理的なデータ表現を維持する。
- 実際に使用したDBMSのバージョンおよびストレージ設定は、実験ごとに別途記録する。