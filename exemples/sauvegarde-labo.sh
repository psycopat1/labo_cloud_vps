#!/bin/bash
# Sauvegarde quotidienne chiffrée. À lancer en root.
set -euo pipefail   # s'arrête à la première erreur

export RESTIC_REPOSITORY=/var/backups/restic
export RESTIC_PASSWORD_FILE=/root/.restic-pass   # à copier aussi hors du serveur

# 1. Export propre de la base : copier les fichiers MySQL en service serait risqué
mkdir -p /var/backups/dumps
docker exec glpi-db sh -c 'exec mysqldump --single-transaction --no-tablespaces -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"' > /var/backups/dumps/glpi.sql

# 2. Sauvegarde chiffrée
restic backup \
  /home/admin/labo \
  /etc/wireguard \
  /etc/ssh/sshd_config.d \
  /var/backups/dumps \
  /var/lib/docker/volumes \
  --exclude /var/lib/docker/volumes/glpi_db_data

# 3. Historique : 7 jours et 4 semaines, même si la liste des dossiers change
restic forget --group-by host --keep-daily 7 --keep-weekly 4 --prune
