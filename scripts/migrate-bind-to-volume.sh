#!/usr/bin/env bash
# Copie un dossier de l'hôte (ancien montage relatif /data/compose/...) vers un volume nommé.
# Usage : ./migrate-bind-to-volume.sh <dossier_source> <volume_cible>
# Arrêter le conteneur concerné AVANT de lancer la copie. La source n'est jamais modifiée.
set -euo pipefail
SRC="${1:?dossier source}"; VOL="${2:?nom du volume cible}"
[ -d "$SRC" ] || { echo "Source introuvable : $SRC" >&2; exit 1; }
docker volume create "$VOL" >/dev/null
docker run --rm -v "$SRC":/from:ro -v "$VOL":/to alpine sh -c 'cp -a /from/. /to/'
echo "Source : $(du -sh "$SRC" | cut -f1)   Volume $VOL : $(docker run --rm -v "$VOL":/v alpine du -sh /v | cut -f1)"
