# docker-files

Source de vérité de toutes les stacks Docker du homelab (ESXi + Photon OS + Portainer).
Contexte complet, décisions et problèmes ouverts : [CLAUDE.md](CLAUDE.md).

## Déployer une stack

Portainer → *Stacks → Add stack → Repository*

- Repository URL : ce dépôt ; reference : `refs/heads/main`
- Compose path : chemin du fichier, ex. `Games/Satisfactory/Servers-Mario/servers-docker-compose.yml`
- Nom de stack : **identique** au nom actuel
- Variables : celles du `.env.example` du dossier, saisies dans *Environment variables*

Ne jamais déplacer ni renommer un compose déjà déployé : Portainer suit le chemin exact.

## Conventions

- **Volumes nommés `external: true`** : créés avant le déploiement (`docker volume create <nom>`) ; un volume
  manquant fait échouer la stack au lieu de démarrer un serveur vide. Pas de chemins relatifs (`./data`).
- **Secrets** : `${VARIABLE}` dans le compose, valeurs dans Portainer, modèle dans `.env.example`.
  Les fichiers `*.env` / `secrets.env` sont ignorés par Git.
- **Archives** : `_archive/` = stacks retirées, conservées pour référence, à ne pas déployer.
- Valider avant de pousser : `docker compose -f <fichier> config > /dev/null`.

## Stacks

| Dossier | Contenu | VM |
|---|---|---|
| `Games/Satisfactory/Servers-Mario` | 4 serveurs (`robtme`), ports 7901-7905 | diaspola |
| `Games/Satisfactory/Servers-JC` | 1 serveur, port 7911 | diaspola |
| `Games/Satisfactory/Servers-Chef` | 2 serveurs, ports 7921-7922 | diaspola |
| `Games/Satisfactory/Servers-Enfants` | 2 serveurs, ports 7931-7932 | diaspola |
| `Games/Minecraft/Servers-Ben` | itzg/minecraft-server, 25565 | diaspola |
| `Games/Subnautica-Nitrox/Servers-Phil` | Nitrox, 11000/udp | diaspola |
| `Tools/audiobookshelf` | Audiobookshelf, 13787 | diaspola |
| `Tools/pihole` | Pi-hole, DNS 53, web 5080/5443 | diaspola |
| `Tools/porkbun-ddns` | DDNS `home.zetegenia.ca` | diaspola |
| `Tools/nginx-proxy-manager` | NPM 80/81/443 | shangrila → diaspola |
| `Tools/Traefik` | essai, non retenu à ce jour | — |

À importer depuis `docker-stacks` : UniFi, qBittorrent + Gluetun, Project Zomboid, MineOS, Portainer, scripts de
sauvegarde, `MIGRATION.md`, `renovate.json`.
