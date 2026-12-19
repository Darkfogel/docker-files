#!/usr/bin/env bash
# Exporte ou importe un volume Docker vers/depuis une archive .tgz (transfert entre VMs, archivage avant suppression).
# Usage : ./volume-tar.sh export <volume> <fichier.tgz>
#         ./volume-tar.sh import <volume> <fichier.tgz>
set -euo pipefail
ACTION="${1:?export|import}"; VOL="${2:?volume}"; FILE="$(realpath -m "${3:?fichier .tgz}")"
DIR="$(dirname "$FILE")"; NAME="$(basename "$FILE")"
case "$ACTION" in
  export) docker run --rm -v "$VOL":/v:ro -v "$DIR":/o alpine tar czf "/o/$NAME" -C /v . ;;
  import) docker volume create "$VOL" >/dev/null
          docker run --rm -v "$VOL":/v -v "$DIR":/o:ro alpine tar xzf "/o/$NAME" -C /v ;;
  *) echo "Action inconnue : $ACTION" >&2; exit 1 ;;
esac
echo "$ACTION terminé : $VOL <-> $FILE"
