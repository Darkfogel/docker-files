# docker-files

Source de vérité de toutes les stacks Docker du homelab (VMs Photon OS sous ESXi, gérées par Portainer 2.45).
Cible : tout regrouper sur **diaspola** (jeux, téléchargements, Pi-hole, Nginx Proxy Manager, UniFi).

- Contexte, décisions, problèmes ouverts : [CLAUDE.md](CLAUDE.md)
- Migration des données et bascule Git vers `main` : [MIGRATION.md](MIGRATION.md) (§11 pour Git)

## Arborescence

```
Tools/
  nginx-proxy-manager/   NPM (venant de shangrila)
  pihole/
  porkbun-ddns/          DDNS home.zetegenia.ca
  audiobookshelf/
  qbittorrent-vpn/       Gluetun + qBittorrent
  unifi/                 contrôleur + MongoDB 3.6 (venant de pogrom)
  _archive/              arch-qbittorrentvpn (ne pas déployer)
Games/
  Satisfactory/Servers-{Mario,Chef,Enfants,JC}/
  Minecraft/{Servers-Ben,MineOS}/
  Subnautica-Nitrox/Servers-Phil/
  ProjectZomboid/Server-01/
  _archive/Barotrauma-Phil/   (ne pas déployer)
Infra/portainer/         déployé en ligne de commande, pas via Portainer
scripts/                 sauvegardes, migration, aide (cloner le dépôt dans /opt/docker-files sur diaspola)
renovate.json            propositions de mise à jour d'images (PR)
```

## Stacks Portainer

Nommer la stack **exactement** comme la colonne « Stack » (mêmes noms de projet, de conteneurs et de réseaux
qu'aujourd'hui). Référence Git : `refs/heads/main`.

| Stack | Compose path | Données | VM |
|---|---|---|---|
| satisfactory-mario | `Games/Satisfactory/Servers-Mario/servers-docker-compose.yml` | volumes existants | diaspola |
| satisfactory-chef-01 | `Games/Satisfactory/Servers-Chef/server01-docker-compose.yml` | volumes existants | diaspola |
| satisfactory-enfants-01 | `Games/Satisfactory/Servers-Enfants/servers-docker-compose.yml` | volumes existants | diaspola |
| satisfactory-jc-01 | `Games/Satisfactory/Servers-JC/servers-docker-compose.yml` | volumes existants | diaspola |
| minecraft-ben-01 | `Games/Minecraft/Servers-Ben/server-01-docker-compose.yml` | volume existant | diaspola |
| mineos | `Games/Minecraft/MineOS/docker-compose.yml` | volume existant (macvlan) | diaspola |
| subnautica-phil | `Games/Subnautica-Nitrox/Servers-Phil/server01-docker-compose.yml` | volumes existants | diaspola |
| zomboid | `Games/ProjectZomboid/Server-01/docker-compose.yml` | volumes existants | diaspola |
| audiobookshelf-01 | `Tools/audiobookshelf/docker-compose.yml` | volumes existants + NAS | diaspola |
| porkbun-ddns | `Tools/porkbun-ddns/docker-compose.yml` | aucune | diaspola |
| pihole | `Tools/pihole/docker-compose.yml` | `pihole_etc` (à créer, MIGRATION §4) | diaspola |
| arch-qbittorrent | `Tools/qbittorrent-vpn/docker-compose.yml` | `qbittorrent_config` (à créer) + NAS | diaspola |
| nginx-proxy-manager | `Tools/nginx-proxy-manager/docker-compose.yml` | `npm_data`, `npm_letsencrypt` (à importer) | shangrila → diaspola |
| unifi | `Tools/unifi/docker-compose.yml` | restauration `.unf` | pogrom → diaspola |
| *(CLI)* portainer | `Infra/portainer/docker-compose.yml` | `portainer_data` | diaspola |

Les stacks déjà déployées depuis Git gardent leur ancien nom de fichier (`servers-docker-compose.yml`…) : on peut
ainsi les faire passer sur `main` sans les recréer (MIGRATION §11). Les nouvelles stacks utilisent
`docker-compose.yml`.

## Conventions

- **Volumes nommés, tous `external: true`.** Un volume manquant fait échouer le déploiement au lieu de démarrer
  avec des données vides. Les volumes à créer le sont *avant* le déploiement (MIGRATION.md).
- **Pas de chemins relatifs** (`./data`) : ils dépendent de l'identifiant de stack Portainer, qui change quand une
  stack est supprimée puis recréée.
- **Secrets** : jamais dans Git. `${VARIABLE}` dans le compose, valeurs dans Portainer (*Environment variables*),
  modèle dans le `.env.example` du dossier. `*.env` et `secrets.env` sont ignorés par Git.
- **Images** : `latest` aujourd'hui, à épingler par digest avec `scripts/running-digests.sh`. Renovate propose ensuite
  les mises à jour en pull requests (serveurs de jeu : approbation manuelle).
- **Redémarrage** : `unless-stopped` partout (sauf exception documentée dans le fichier).
- **Réseau partagé** `proxy` (NPM ↔ services web) : `scripts/00-create-networks.sh`.
- **Archives** : `_archive/` = stacks retirées, gardées pour référence.
- **Git** : `main` = ce qui est déployé. Travail sur une branche, merge par pull request, tag `deploy-AAAA-MM-JJ`
  après chaque vague validée.
- Valider avant de pousser : la commande de MIGRATION.md §11 G2 (une ligne, sur diaspola, via l'image `docker:cli`).

## Déployer une stack (Portainer → Stacks → Add stack → Repository)

1. Name : la colonne « Stack » ci-dessus.
2. Repository URL / authentification : ce dépôt ; reference : `refs/heads/main`.
3. Compose path : la colonne « Compose path ».
4. Environment variables : celles du `.env.example` et les secrets.
5. *GitOps updates* : seulement pour `porkbun-ddns` et `audiobookshelf-01` (pas pour les jeux, Pi-hole, NPM, UniFi).
