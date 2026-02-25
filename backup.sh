#!/usr/bin/env bash
set -euo pipefail

DATE="$(date +%F)"
BKROOT="$HOME/backups/openedx-full-$DATE"
mkdir -p "$BKROOT"

echo "[1/6] Backup openedx-docker repo"
tar -czf "$BKROOT/openedx-docker-repo.tar.gz" -C "$HOME" openedx-docker

echo "[2/6] Backup tutor env"
tar -czf "$BKROOT/tutor-env.tar.gz" -C "$HOME" .local/share/tutor

echo "[3/6] Backup media (if present)"
if [ -d "$HOME/openedx-media" ]; then
  tar -czf "$BKROOT/openedx-media.tar.gz" -C "$HOME" openedx-media
else
  echo "INFO: ~/openedx-media not found, skipping"
fi

echo "[4/6] Dump MySQL"
MYSQL_CONT=$(docker ps --format "{{.Names}}" | grep -E "tutor_local-mysql|mysql" | head -n1 || true)
if [ -n "${MYSQL_CONT:-}" ]; then
  docker exec "$MYSQL_CONT" sh -lc 'mysqldump --all-databases -uroot -p"$MYSQL_ROOT_PASSWORD"' > "$BKROOT/mysql_all.sql"
  gzip -9 "$BKROOT/mysql_all.sql"
else
  echo "WARN: mysql container not found"
fi

echo "[5/6] Dump Mongo"
MONGO_CONT=$(docker ps --format "{{.Names}}" | grep -E "tutor_local-mongodb|mongo" | head -n1 || true)
if [ -n "${MONGO_CONT:-}" ]; then
  docker exec "$MONGO_CONT" sh -lc 'mongodump --archive' > "$BKROOT/mongo.archive"
  gzip -9 "$BKROOT/mongo.archive"
else
  echo "WARN: mongo container not found"
fi

echo "[6/6] Bundle + checksum"
cd "$HOME/backups"
tar -czf "openedx-full-backup-$DATE.tar.gz" "openedx-full-$DATE"
sha256sum "openedx-full-backup-$DATE.tar.gz" > "openedx-full-backup-$DATE.tar.gz.sha256"

echo "DONE:"
echo "  $HOME/backups/openedx-full-backup-$DATE.tar.gz"
echo "  $HOME/backups/openedx-full-backup-$DATE.tar.gz.sha256"
