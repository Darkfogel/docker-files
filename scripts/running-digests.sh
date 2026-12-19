#!/usr/bin/env bash
# Affiche l'image EXACTE (avec digest) de chaque conteneur, pour épingler les versions dans les compose :
#   image: nom:tag@sha256:...
set -euo pipefail
for c in $(docker ps -a --format '{{.Names}}'); do
  id=$(docker inspect -f '{{.Image}}' "$c")
  ref=$(docker inspect -f '{{.Config.Image}}' "$c")
  dig=$(docker image inspect -f '{{if .RepoDigests}}{{index .RepoDigests 0}}{{else}}(pas de digest){{end}}' "$id" 2>/dev/null || echo "(inconnu)")
  printf '%-38s %-42s %s\n' "$c" "$ref" "$dig"
done
