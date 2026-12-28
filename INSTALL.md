# Installation and Verification

This guide explains how to install MySQL, SQLite, MongoDB, Redis, and the binary analysis tools used in this project.

## Tested Environment

- Ubuntu 26.04.1 LTS (Resolute Raccoon)
- x86_64
- Linux kernel 7.0.0-56-generic

Check your operating system and CPU architecture:

```bash
cat /etc/os-release
uname -m
uname -r
```

## 1. Basic Tools

Update the package index and install the tools required for binary analysis, JSON processing, and repository setup:

```bash
sudo apt update
sudo apt install -y xxd binutils curl gnupg jq coreutils
```

Verify the installation:

```bash
xxd -v
objdump --version
curl --version
gpg --version
jq --version
sha256sum --version
```

### Generate and Verify SHA-256 Checksums

Generate a checksum file for an artifact:

```bash
sha256sum path/to/file > checksums.sha256
```

Verify the file against the recorded checksum:

```bash
sha256sum --check checksums.sha256
```

A successful verification prints the file name followed by `OK`. Run the verification from the same directory and with the same relative file path used to generate the checksum.

## 2. MySQL

Install the MySQL server and client, then enable and start the service:

```bash
sudo apt install -y mysql-server mysql-client
sudo systemctl enable --now mysql
```

Check the installed version, connect to the server, and verify the service status:

```bash
mysql --version
sudo mysql -e "SELECT VERSION();"
systemctl is-active mysql
```

The service is running correctly if the final command prints `active`.

## 3. SQLite

Install SQLite:

```bash
sudo apt install -y sqlite3
```

Check the installed version and run a basic query:

```bash
sqlite3 --version
sqlite3 :memory: 'SELECT sqlite_version();'
```

## 4. MongoDB

Import the signing key for the official MongoDB 9.0 repository:

```bash
curl -fsSL https://pgp.mongodb.com/server-9.asc \
  | sudo gpg --dearmor \
    -o /usr/share/keyrings/mongodb-server-9.gpg
```

Add the repository for Ubuntu 26.04 (`resolute`):

```bash
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-9.gpg] https://repo.mongodb.org/apt/ubuntu resolute/mongodb-org/9.0 multiverse" \
  | sudo tee /etc/apt/sources.list.d/mongodb-org-9.0.list
```

Update the package index, inspect the available package, install MongoDB, and start the service:

```bash
sudo apt update
apt-cache policy mongodb-org
sudo apt install -y mongodb-org
sudo systemctl enable --now mongod
```

Check the installed version, connect to the server, and verify the service status:

```bash
mongod --version
mongosh --quiet --eval 'db.version()'
systemctl is-active mongod
```

The service is running correctly if the final command prints `active`.

> [!NOTE]
> If your Ubuntu codename is not `resolute`, confirm that MongoDB 9.0 supports your Ubuntu version and replace the codename in the repository URL with the appropriate value.

## 5. Redis

Install the Redis server and client tools, then enable and start the service:

```bash
sudo apt install -y redis-server redis-tools
sudo systemctl enable --now redis-server
```

Check the installed version, test the server response, and verify the service status:

```bash
redis-server --version
redis-cli ping
systemctl is-active redis-server
```

Redis is running correctly if `redis-cli ping` prints `PONG` and the final command prints `active`.

## 6. Verify All Installations

Check all installed versions:

```bash
mysql --version
sqlite3 --version
mongod --version
redis-server --version
xxd -v
jq --version
sha256sum --version
```

Check the status of all background services:

```bash
systemctl is-active mysql mongod redis-server
```

If all services are running, the command prints:

```text
active
active
active
```

## Verified Version Examples

The following versions were installed in the tested environment in December 2026. The versions installed on your system may differ depending on the packages available when you run the commands.

| Software | Version |
| --- | --- |
| MySQL | 8.4.13 |
| SQLite | 3.46.1 |
| MongoDB | 9.0.9 |
| Redis | 8.0.5 |

## Troubleshooting Services

If a service does not start, inspect its status and recent logs:

```bash
systemctl status mysql mongod redis-server --no-pager
sudo journalctl -u mysql -u mongod -u redis-server -n 100 --no-pager
```
