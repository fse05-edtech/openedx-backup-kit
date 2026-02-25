#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: ./restore.sh /path/to/openedx-full-backup-YYYY-MM-DD.tar.gz"
  exit 1
fi

BACKUP="$1"
WORKDIR="$HOME/restore-openedx-$(date +%F-%H%M)"
mkdir -p "$WORKDIR"
tar -xzf "$BACKUP" -C "$WORKDIR"

BKSUB=$(find "$WORKDIR" -maxdepth 2 -type d -name "openedx-full-*" | head -n1)
if [ -z "${BKSUB:-}" ]; then
  echo "ERROR: Could not find extracted openedx-full-* folder inside $WORKDIR"
  exit 1
fi
echo "Using extracted folder: $BKSUB"

echo "[1/7] Restore openedx-docker -> ~/openedx-docker"
rm -rf "$HOME/openedx-docker"
tar -xzf "$BKSUB/openedx-docker-repo.tar.gz" -C "$HOME"

echo "[2/7] Restore tutor env -> ~/.local/share/tutor"
mkdir -p "$HOME/.local/share"
rm -rf "$HOME/.local/share/tutor"
tar -xzf "$BKSUB/tutor-env.tar.gz" -C "$HOME"

echo "[3/7] Restore media (if present)"
if [ -f "$BKSUB/openedx-media.tar.gz" ]; then
  rm -rf "$HOME/openedx-media"
  tar -xzf "$BKSUB/openedx-media.tar.gz" -C "$HOME"
else
  echo "INFO: openedx-media archive not found in backup, skipping"
fi

echo "[4/7] Start Tutor (docker containers)"
if command -v tutor >/dev/null 2>&1; then
  tutor local start -d || true
else
  echo "WARN: tutor command not found. Install tutor then run: tutor local start -d"
fi

echo "[5/7] Restore MySQL dump (if present)"
MYSQL_CONT=$(docker ps --format "{{.Names}}" | grep -E "tutor_local-mysql|mysql" | head -n1 || true)
if [ -n "${MYSQL_CONT:-}" ] && [ -f "$BKSUB/mysql_all.sql.gz" ]; then
  gunzip -c "$BKSUB/mysql_all.sql.gz" | docker exec -i "$MYSQL_CONT" sh -lc 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"'
else
  echo "INFO: MySQL restore skipped (container not running yet OR dump missing)"
fi

echo "[6/7] Restore Mongo dump (if present)"
MONGO_CONT=$(docker ps --format "{{.Names}}" | grep -E "tutor_local-mongodb|mongo" | head -n1 || true)
if [ -n "${MONGO_CONT:-}" ] && [ -f "$BKSUB/mongo.archive.gz" ]; then
  gunzip -c "$BKSUB/mongo.archive.gz" | docker exec -i "$MONGO_CONT" sh -lc 'mongorestore --archive --drop'
else
  echo "INFO: Mongo restore skipped (container not running yet OR dump missing)"
fi

echo "[7/7] Done"
echo "Check services:"
echo "  docker ps"
echo "  tutor local status (if available)"
