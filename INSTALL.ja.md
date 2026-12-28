# インストールと動作確認

この文書では、データベースの内部構造を調査するために使用する MySQL、SQLite、MongoDB、Redis と、バイナリ解析用ツールのインストール方法を説明します。

## 動作確認済み環境

- Ubuntu 26.04.1 LTS (Resolute Raccoon)
- x86_64
- Linux kernel 7.0.0-56-generic

OS と CPU アーキテクチャは次のコマンドで確認できます。

```bash
cat /etc/os-release
uname -m
uname -r
```

## 1. 基本ツール

パッケージ一覧を更新し、バイナリ解析、JSON の処理、リポジトリ登録に使用するツールをインストールします。

```bash
sudo apt update
sudo apt install -y xxd binutils curl gnupg jq coreutils
```

インストールを確認します。

```bash
xxd -v
objdump --version
curl --version
gpg --version
jq --version
sha256sum --version
```

### SHA-256 チェックサムの作成と検証

成果物のチェックサムファイルを作成します。

```bash
sha256sum path/to/file > checksums.sha256
```

記録したチェックサムとファイルが一致するか検証します。

```bash
sha256sum --check checksums.sha256
```

検証に成功すると、ファイル名の後に `OK` と表示されます。チェックサムを作成したときと同じディレクトリおよび相対ファイルパスで検証してください。

## 2. MySQL

MySQL のサーバーとクライアントをインストールし、サービスを起動します。

```bash
sudo apt install -y mysql-server mysql-client
sudo systemctl enable --now mysql
```

バージョン、サーバーへの接続、サービスの状態を確認します。

```bash
mysql --version
sudo mysql -e "SELECT VERSION();"
systemctl is-active mysql
```

最後のコマンドで `active` と表示されれば、サービスは正常に起動しています。

## 3. SQLite

SQLite をインストールします。

```bash
sudo apt install -y sqlite3
```

バージョンと基本的なクエリの実行を確認します。

```bash
sqlite3 --version
sqlite3 :memory: 'SELECT sqlite_version();'
```

## 4. MongoDB

MongoDB 9.0 の公式リポジトリで使用する署名鍵を登録します。

```bash
curl -fsSL https://pgp.mongodb.com/server-9.asc \
  | sudo gpg --dearmor \
    -o /usr/share/keyrings/mongodb-server-9.gpg
```

Ubuntu 26.04（`resolute`）用のリポジトリを追加します。

```bash
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-9.gpg] https://repo.mongodb.org/apt/ubuntu resolute/mongodb-org/9.0 multiverse" \
  | sudo tee /etc/apt/sources.list.d/mongodb-org-9.0.list
```

パッケージ一覧を更新して利用可能なパッケージを確認し、MongoDB をインストールしてサービスを起動します。

```bash
sudo apt update
apt-cache policy mongodb-org
sudo apt install -y mongodb-org
sudo systemctl enable --now mongod
```

バージョン、サーバーへの接続、サービスの状態を確認します。

```bash
mongod --version
mongosh --quiet --eval 'db.version()'
systemctl is-active mongod
```

最後のコマンドで `active` と表示されれば、サービスは正常に起動しています。

> [!NOTE]
> Ubuntu のコードネームが `resolute` 以外の場合は、利用している Ubuntu バージョンを MongoDB 9.0 がサポートしているか確認し、リポジトリ URL のコードネームを適切な値に変更してください。

## 5. Redis

Redis のサーバーとクライアントツールをインストールし、サービスを起動します。

```bash
sudo apt install -y redis-server redis-tools
sudo systemctl enable --now redis-server
```

バージョン、サーバーからの応答、サービスの状態を確認します。

```bash
redis-server --version
redis-cli ping
systemctl is-active redis-server
```

`redis-cli ping` で `PONG`、最後のコマンドで `active` と表示されれば正常です。

## 6. インストールの一括確認

各ソフトウェアのバージョンをまとめて確認します。

```bash
mysql --version
sqlite3 --version
mongod --version
redis-server --version
xxd -v
jq --version
sha256sum --version
```

常駐サービスの状態をまとめて確認します。

```bash
systemctl is-active mysql mongod redis-server
```

すべて正常に起動している場合は、次のように表示されます。

```text
active
active
active
```

## 確認済みバージョンの例

2026 年 12 月に動作確認した環境では、次のバージョンがインストールされました。実際に導入されるバージョンは、実行時点のパッケージリポジトリによって異なる場合があります。

| ソフトウェア | バージョン |
| --- | --- |
| MySQL | 8.4.13 |
| SQLite | 3.46.1 |
| MongoDB | 9.0.9 |
| Redis | 8.0.5 |

## サービスが起動しない場合

サービスの状態と直近のログを確認します。

```bash
systemctl status mysql mongod redis-server --no-pager
sudo journalctl -u mysql -u mongod -u redis-server -n 100 --no-pager
```
