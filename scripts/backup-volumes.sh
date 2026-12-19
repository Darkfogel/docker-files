#!/usr/bin/env bash
# Sauvegarde chaque volume Docker local en .tgz (hors partages NAS DS920-* et volumes anonymes).
# Usage : BACKUP_DIR=/chemin/de/sauvegarde ./backup-volumes.sh
# Les sauvegardes se font à chaud : correctes pour des sauvegardes de jeu ; pour UniFi, utiliser
# la sauvegarde .unf du contrôleur plutôt que la copie brute de MongoDB.
set -euo pipefail
BACKUP_DIR="${BACKUP_DIR:?Définir BACKUP_DIR (ex. /var/lib/docker/volumes/DS920-Sources/_data/backups/$(hostname))}"
KEEP_DAYS="${KEEP_DAYS:-14}"
STAMP="$(date +%F)"
DEST="$BACKUP_DIR/$STAMP"
mkdir -p "$DEST"
for v in $(docker volume ls -q); do
  case "$v" in DS920-*) continue ;; esac
  [[ "$v" =~ ^[0-9a-f]{64}$ ]] && continue
  echo "→ $v"
  docker run --rm -v "$v":/v:ro -v "$DEST":/out alpine tar czf "/out/$v.tgz" -C /v .
done
# Rétention : supprime uniquement les dossiers datés (AAAA-MM-JJ) directement sous BACKUP_DIR
find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -name '20??-??-??' -mtime +"$KEEP_DAYS" -exec rm -rf {} +
echo "Terminé : $DEST"
