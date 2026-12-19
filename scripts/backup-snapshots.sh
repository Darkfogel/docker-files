#!/usr/bin/env bash
# Sauvegarde quotidienne par INSTANTANÉS (rsync + liens physiques) : un dossier daté par jour et par cible ;
# les fichiers inchangés ne sont pas dupliqués. Remplace un miroir `rsync --delete`, qui propage aussi
# les suppressions (et une éventuelle corruption) à la copie.
# Cibles : scripts/backup-targets.conf
#
# Usage  : BACKUP_ROOT=/mnt/backups ./backup-snapshots.sh
# Cron   : 0 3 * * * BACKUP_ROOT=/mnt/backups /opt/docker-files/scripts/backup-snapshots.sh >> /var/log/docker-backup.log 2>&1
# Avant le premier lancement : `touch $BACKUP_ROOT/.backup-target` (une fois la destination vérifiée).
# Prérequis destination : système de fichiers qui gère les liens physiques (ext4, xfs, btrfs, NFS).
#   Test : cd $BACKUP_ROOT && touch t && ln t t2 && echo OK ; rm t t2
set -uo pipefail

BACKUP_ROOT="${BACKUP_ROOT:?Définir BACKUP_ROOT (ex. /mnt/backups)}"
KEEP="${KEEP:-30}"                                   # instantanés conservés par cible
CONF="${CONF:-$(dirname "$(readlink -f "$0")")/backup-targets.conf}"
VOLUMES_ROOT="${VOLUMES_ROOT:-/var/lib/docker/volumes}"
HOST="$(hostname)"
STAMP="$(date +%F)"
log() { echo "$(date '+%F %T') $*"; }

# Garde-fou : refuse d'écrire si la destination n'est pas celle attendue (montage absent -> disque système rempli).
[ -f "$BACKUP_ROOT/.backup-target" ] || { log "ERREUR : $BACKUP_ROOT/.backup-target introuvable (destination non montée ?)"; exit 1; }
[ -f "$CONF" ] || { log "ERREUR : configuration introuvable : $CONF"; exit 1; }

errors=0
while read -r source sub _; do
  [[ -z "${source:-}" || "$source" == \#* ]] && continue
  sub="${sub:-.}"
  optional=0
  if [[ "$source" == \?* ]]; then optional=1; source="${source#\?}"; fi

  matches=()
  if [[ "$source" == /* ]]; then
    [ -d "$source" ] && matches+=("$source")
  else
    for d in "$VOLUMES_ROOT"/$source; do [ -d "$d/_data" ] && matches+=("$d/_data"); done
  fi
  if [ ${#matches[@]} -eq 0 ]; then
    if [ "$optional" -eq 1 ]; then continue; fi
    log "ERREUR : source introuvable : $source"; errors=$((errors+1)); continue
  fi

  for base in "${matches[@]}"; do
    if [[ "$source" == /* ]]; then name="$(echo "${base#/}" | tr '/' '_')"
    else name="$(basename "$(dirname "$base")")"; fi
    src="$base/$sub"
    [ -d "$src" ] || { log "ignoré : $name ($sub absent)"; continue; }

    key="${sub//\//_}"; [ "$key" = "." ] && key="all"
    target="$BACKUP_ROOT/$HOST/$name/$key"
    mkdir -p "$target"
    link=(); [ -d "$target/latest" ] && link=(--link-dest="$target/latest")
    tmp="$target/.$STAMP.partial"
    rm -rf "$tmp"
    if rsync -a "${link[@]}" "$src"/ "$tmp"/; then
      rm -rf "${target:?}/$STAMP"; mv "$tmp" "$target/$STAMP"
      ln -sfn "$STAMP" "$target/latest"
      # rétention : ne garde que les KEEP instantanés les plus récents
      ls -1d "$target"/20??-??-?? 2>/dev/null | head -n -"$KEEP" | xargs -r rm -rf
      log "ok : $name/$key"
    else
      log "ERREUR rsync : $name/$key"; rm -rf "$tmp"; errors=$((errors+1))
    fi
  done
done < "$CONF"

if [ "$errors" -eq 0 ]; then
  date '+%F %T' > "$BACKUP_ROOT/$HOST/last-success"
  log "Terminé sans erreur"
else
  log "Terminé avec $errors erreur(s)"; exit 1
fi
