#!/usr/bin/env bash
# Liste les variables d'environnement d'un conteneur pour les reporter dans un compose.
# Les noms qui ressemblent à des secrets sont remplacés par ${NOM} (à saisir dans Portainer).
# Usage : ./dump-env.sh <conteneur>
set -euo pipefail
docker inspect "${1:?nom du conteneur}" --format '{{range .Config.Env}}{{println .}}{{end}}' \
  | grep -Ev '^(PATH|HOME|HOSTNAME|TERM|LANG|LC_ALL|container)=' \
  | sed -E 's/^([^=]*(PASS|SECRET|TOKEN|KEY|USER|CRED|AUTH)[^=]*)=.*/\1=${\1}   # sensible : à saisir dans Portainer/I'
