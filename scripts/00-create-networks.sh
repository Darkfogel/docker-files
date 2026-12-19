#!/usr/bin/env bash
# Crée le réseau partagé `proxy` (Nginx Proxy Manager <-> services web). Sans effet s'il existe déjà.
set -euo pipefail
docker network inspect proxy >/dev/null 2>&1 && { echo "Réseau proxy : déjà présent"; exit 0; }
docker network create proxy
echo "Réseau proxy créé"
