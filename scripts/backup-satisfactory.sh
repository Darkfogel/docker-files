#!/usr/bin/env bash
# Sauvegarde quotidienne des serveurs Satisfactory de diaspola : miroir du dossier saved/ de chaque volume
# satisfactory-* vers le NAS, un sous-dossier par serveur (nom du volume sans « satisfactory- »).
# Défaut connu, gardé tel quel (décision du 2026-12-23) : rsync --delete propage aussi une suppression ou une
# corruption de la nuit (pas d’historique côté NAS).
# Outils (Pi-hole, NPM, etc.) : NON concernés (backup-volumes.sh).
#
# Installation sur diaspola (pas de git sur l'hôte) :
#   curl -fsSL -o /usr/local/bin/backup-satisfactory.sh https://raw.githubusercontent.com/Darkfogel/docker-files/main/scripts/backup-satisfactory.sh
#   chmod +x /usr/local/bin/backup-satisfactory.sh
# Cron (heure de Toronto : ligne CRON_TZ=America/Toronto en tête de crontab, l’hôte est en UTC) : 0 2 * * * /usr/local/bin/backup-satisfactory.sh >> /var/log/backup-satisfactory.log 2>&1

set -euo pipefail

SOURCE_ROOT="/var/lib/docker/volumes"
MOUNT="${MOUNT:-/mnt/backups_docker}"               # partage NAS //192.168.0.60/backups_docker (fstab)
DEST_ROOT="${DEST_ROOT:-$MOUNT/satisfactory}"

# Garde-fou : sans le NAS, on écrirait sur le disque de la VM (cas vécu avec nofail jusqu'au 2026-12-21).
mountpoint -q "$MOUNT" || { echo "ERREUR $(date -Is) : $MOUNT non monte (NAS), rien copie" >&2; exit 1; }
echo "=== $(date -Is)"
mkdir -p "$DEST_ROOT"

for volume_path in "$SOURCE_ROOT"/satisfactory-*; do
    # Ignore si aucun dossier ne correspond
    [ -d "$volume_path" ] || continue

    volume_name="$(basename "$volume_path")"
    server_name="${volume_name#satisfactory-}"

    source_backups="$volume_path/_data/saved"
    dest_backups="$DEST_ROOT/$server_name"

    if [ -d "$source_backups" ]; then
        echo "Copie des backups du serveur '$server_name'..."
        mkdir -p "$dest_backups"

        rsync -a --delete "$source_backups"/ "$dest_backups"/

        echo "Terminé : $dest_backups"
    else
        echo "Aucun dossier backups trouvé pour '$server_name' : $source_backups"
    fi
done
