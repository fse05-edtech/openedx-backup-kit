# openedx-backup-kit

Backup & restore scripts for Open edX (Tutor) running via Docker.

## What gets backed up
- `~/openedx-docker` (your deploy repo)
- `~/.local/share/tutor` (Tutor configuration + data)
- `~/openedx-media` (if exists)
- MySQL: `mysqldump --all-databases` from Tutor mysql container
- MongoDB: `mongodump --archive` from Tutor mongodb container

Backups are stored under:
- `~/backups/openedx-full-YYYY-MM-DD/` (components)
- bundled as: `~/backups/openedx-full-backup-YYYY-MM-DD.tar.gz`
- checksum: `~/backups/openedx-full-backup-YYYY-MM-DD.tar.gz.sha256`

## Backup
```bash
cd ~/openedx-backup-kit
./backup.sh
ls -lh ~/backups/openedx-full-backup-*.tar.gz*
