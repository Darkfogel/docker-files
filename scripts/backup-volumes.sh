#!/usr/bin/env bash
# Sauvegarde quotidienne des volumes Docker des outils de diaspola : une archive .tgz par volume et par jour,
# créée dans un conteneur alpine (l'hôte Photon n'a pas tar). L'archive conserve propriétaires et droits
# (UniFi = 999, etc.) : la destination CIFS (forceuid, nounix) ne le ferait pas pour des fichiers copiés.
# Satisfactory : NON concerné (miroir séparé, scripts/backup-satisfactory.sh → $MOUNT/satisfactory/).
#
# Installation sur diaspola (pas de git sur l'hôte) :
#   curl -fsSL -o /usr/local/bin/backup-volumes.sh https://raw.githubusercontent.com/Darkfogel/docker-files/main/scripts/backup-volumes.sh
#   chmod +x /usr/local/bin/backup-volumes.sh
# Cron (heure de Toronto : ligne CRON_TZ=America/Toronto en tête de crontab, l’hôte est en UTC) : 30 2 * * * /usr/local/bin/backup-volumes.sh >> /var/log/backup-volumes.log 2>&1
#
# Restauration d'un volume (conteneur arrêté) :
#   docker run --rm -v <volume>:/v -v <dossier du jour>:/b:ro alpine sh -c 'tar xzf /b/<volume>.tgz -C /v'
#
# Limites : copie à chaud. Pi-hole, NPM, Portainer (SQLite/BoltDB) écrivent peu, mais une archive peut tomber en
# pleine écriture : garder aussi les exports intégrés (UniFi .unf dans unifi_backup, Portainer Settings → Backup,
# Pi-hole Teleporter). UniFi : seulement unifi_backup (.unf), jamais la copie brute de MongoDB (unifi_db).
set -uo pipefail

MOUNT="${MOUNT:-/mnt/backups_docker}"               # partage NAS //192.168.0.60/backups_docker (fstab)
BACKUP_DIR="${BACKUP_DIR:-$MOUNT/docker}"
KEEP="${KEEP:-30}"                                    # nombre de jours conservés
IMAGE="${IMAGE:-alpine:3}"
VOLUMES="${VOLUMES:-pihole_etc qbittorrent_config gluetun_data npm_data npm_letsencrypt portainer_data unifi_backup}"
STAMP="$(date +%F)"
DEST="$BACKUP_DIR/$STAMP"
log() { echo "$(date '+%F %T') $*"; }

log "=== début ($STAMP)"
# Garde-fou : sans le NAS, on écrirait sur le disque de la VM (cas vécu avec nofail jusqu'au 2026-12-21).
mountpoint -q "$MOUNT" || { log "ERREUR : $MOUNT n'est pas monté (NAS)"; exit 1; }
mkdir -p "$DEST" || { log "ERREUR : impossible de créer $DEST"; exit 1; }

errors=0
for v in $VOLUMES; do
  if ! docker volume inspect "$v" >/dev/null 2>&1; then
    log "ERREUR : volume introuvable : $v"; errors=$((errors+1)); continue
  fi
  rm -f "$DEST/.$v.tgz.partial"
  if docker run --rm -v "$v":/v:ro -v "$DEST":/out "$IMAGE" \
       sh -c "tar czf /out/.$v.tgz.partial -C /v . && gzip -t /out/.$v.tgz.partial"; then
    mv -f "$DEST/.$v.tgz.partial" "$DEST/$v.tgz"
    log "ok : $v ($(du -h "$DEST/$v.tgz" | cut -f1))"
  else
    log "ERREUR : archive de $v"; rm -f "$DEST/.$v.tgz.partial"; errors=$((errors+1))
  fi
done

# Rétention : garde les KEEP dossiers datés les plus récents (seulement des noms AAAA-MM-JJ sous BACKUP_DIR).
ls -1d "$BACKUP_DIR"/20??-??-?? 2>/dev/null | sort | head -n -"$KEEP" | while read -r old; do
  rm -rf "$old" && log "supprimé (rétention) : $(basename "$old")"
done

if [ "$errors" -eq 0 ]; then
  date '+%F %T' > "$BACKUP_DIR/last-success"
  log "=== terminé sans erreur"
else
  log "=== terminé avec $errors erreur(s)"; exit 1
fi
