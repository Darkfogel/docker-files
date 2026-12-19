#!/usr/bin/env bash
# Valide la syntaxe de tous les compose du dépôt (hors _archive) avec `docker compose config`.
# Le plugin Compose n'est pas installé sur Photon OS : la validation tourne dans l'image officielle
# docker:cli (qui l'inclut). `config` n'a pas besoin du démon ; rien n'est déployé ni modifié.
# Ne vérifie PAS l'existence des volumes/réseaux `external` (voir `docker volume ls` avant chaque bascule).
# Usage : scripts/validate-compose.sh [racine du dépôt]   (défaut : dossier parent de ce script)
set -euo pipefail
ROOT="$(readlink -f "${1:-$(dirname "$(readlink -f "$0")")/..}")"

# Valeurs factices pour les variables obligatoires (${VAR:?...}) : seule la syntaxe est testée.
docker run --rm -v "$ROOT":/w:ro -w /w \
  -e APIKEY=x -e SECRETAPIKEY=x -e MINEOS_IP=192.168.0.250 -e UNIFI_TAG=test \
  docker:cli sh -c '
    rc=0
    for f in $(find . -name "*docker-compose*.yml" ! -path "*/_archive/*" | sort); do
      if docker compose -f "$f" config -q 2>/tmp/err; then echo "OK      $f"
      else echo "ERREUR  $f"; sed "s/^/        /" /tmp/err; rc=1; fi
    done
    exit $rc'
