# Contexte du projet : homelab Docker (ESXi + Photon OS + Portainer)

Ce dépôt (`docker-files`) est **la source de vérité unique** de toutes les stacks et conteneurs du homelab.
Il résume des semaines de travail préalable (projet Claude « HomeLab - Docker »). Réponds en français.
Ne devine pas ce qui est marqué « non vérifié » : demande-le à l'utilisateur.

## Infrastructure

- Hôte ESXi 7.0 (fin de support depuis oct. 2025 ; migration vers 8.0 à prévoir à terme).
- 3 VMs Photon OS 5.0, Docker, noyau `-esx`, démarrage UEFI. Réseau 192.168.0.0/24, passerelle 192.168.0.1.
- NAS Synology à 192.168.0.60 (partages `media` et `sources`), monté en CIFS dans les volumes Docker
  `DS920-Media` et `DS920-Sources`. Rempli à 91 % : prévoir la place avant d'y écrire des sauvegardes.

| VM | Rôle actuel | État |
|---|---|---|
| **diaspola** (hostname `photon-machine`) | jeux, qBittorrent+Gluetun, Pi-hole, Audiobookshelf, DDNS, Portainer | **À jour** |
| **shangrila** | Nginx Proxy Manager (80/81/443) + agent Portainer 2.33.2 | Docker 23.0.2, MAJ en attente |
| **pogrom** | UniFi (contrôleur + Mongo 3.6) + ancien Portainer + agent 2.33.2 | Docker 23.0.2, MAJ en attente |

### diaspola : conteneurs (audit du 2026-12-17)
Satisfactory ×11 (4 stacks : Mario ×4 `robtme/...`, Chef ×3, Enfants ×2, JC ×1, tous `wolveix/...` sauf Mario),
Zomboid, Subnautica Nitrox, Minecraft Ben, MineOS (macvlan), qBittorrent+Gluetun, Pi-hole, Audiobookshelf,
porkbun-ddns, Portainer. Anciens conteneurs arrêtés : barotrauma-phil-01, minecraft-01, minecraft-ben-01.
Toutes les images sont en `:latest` (Audiobookshelf en `:edge`).

> Écart à vérifier : l'audit compte Chef ×3, le compose `Servers-Chef` n'en déclare que 2 (`chef-01`, `chef-02`).

## Décisions prises

1. **Tout consolider sur diaspola** (NPM, UniFi, un seul Portainer). Shangrila et pogrom seront vidées puis
   éteintes, conservées intactes 2 à 3 semaines. Alternative non retenue : 2 VMs (infra + jeux). Risque connu :
   diaspola devient un point unique (Pi-hole inclus) ; planifier les redémarrages hors des heures d'usage.
2. **Git comme source de vérité** (ce dépôt), stacks déployées par Portainer (*Add stack → Repository*), nom de
   stack identique à celui d'aujourd'hui.
3. **Volumes nommés, tous `external: true`** : un volume manquant doit faire échouer le déploiement, jamais
   démarrer à vide. **Pas de chemins relatifs** (`./data`) : ils dépendent de l'ID de stack Portainer.
4. **Secrets hors de Git** : `${VARIABLE}` dans les compose, valeurs saisies dans Portainer, `.env.example` versionné.
   Le `.gitignore` bloque `*.env`, `.env*` (sauf `.env.example`), `secrets/`, `acme.json`, `*.key`, `*.pem`.
5. **Images épinglées par digest** (`scripts/running-digests.sh`), mises à jour proposées par Renovate ; serveurs
   de jeu : approbation manuelle.
6. **Port 8080** : qBittorrent (via Gluetun) passe à `QBT_WEBUI_PORT=8081` avant de déployer UniFi, qui en a besoin.

**Non tranché : Traefik ou Nginx Proxy Manager.** Le plan prévoit NPM consolidé sur diaspola, mais
`Tools/Traefik/` (essai v3.5, ports 80/443/7777/8888, dashboard `traefik.home.arpa`) existe dans le dépôt.
Demander à l'utilisateur avant de toucher au reverse proxy. Les deux ne peuvent pas cohabiter sur 80/443.

## Git et déploiement

- `main` : branche de référence. Le 2026-12-19, `feature/infra-traefik-ddns` (branche de test qui servait au
  déploiement) y a été fusionnée en fast-forward ; `satisfactory-poc` y était déjà incluse.
- **Non vérifié** : quelle branche chaque stack Portainer suit (`main` ou `feature/infra-traefik-ddns`). Tant que ce
  n'est pas vérifié, **ne pas supprimer `feature/infra-traefik-ddns`** sur `origin`, et ne pas déplacer ni renommer
  un compose déjà déployé : Portainer référence le chemin exact (ex. `/data/compose/37/Games/Satisfactory/...`).
  Pour repointer une stack : *Stack → Editor → Repository reference* = `refs/heads/main`.
- Travail en cours sur des branches `chore/...` ou `feature/...`, fusionnées dans `main` par PR.
- Valider tout compose avant de pousser : `docker compose -f <fichier> config > /dev/null` (Docker n'est pas
  installé sur le poste Windows de l'utilisateur : le faire sur diaspola ou dans un conteneur).

## Ce qui est fait

- **Photon OS de diaspola** : noyau 6.12.122, Docker 29.8.0, tdnf 3.6.7, rpm 6.1.1. `tdnf check-update` ne propose plus rien.
- **Portainer de diaspola** : 2.45.5 (image épinglée), conteneur recréé en `docker run` (ports 8000 et 9443,
  `--restart=always`, volume `portainer_data`). Ancien conteneur renommé `portainer-old` puis à supprimer.
- **Dépôt `docker-stacks`** généré dans le projet Claude (16 compose, scripts, `MIGRATION.md`, `README.md`) :
  **pas encore importé ici** (voir « À faire » n° 2).
- **Script de sauvegarde** `backup-snapshots.sh` + `backup-targets.conf` (dans `docker-stacks`, voir plus bas).
- **Ce dépôt (2026-12-19)** : `.gitignore` / `.gitattributes` (LF), `external: true` sur les volumes nommés des
  jeux (Satisfactory ×4 stacks, Minecraft Ben, Subnautica), secrets porkbun-ddns en `${APIKEY}` / `${SECRETAPIKEY}`,
  ancien `arch-qbittorrentvpn` déplacé dans `Tools/_archive/`. Historique Git vérifié : aucune vraie clé commitée.

## Leçons de la mise à jour de Photon (à réutiliser sur shangrila et pogrom)

- **Snapshot ESXi avant toute mise à jour.** La mise à jour de `linux-esx` **supprime l'ancien noyau** : il n'y a
  pas de noyau de repli dans GRUB.
- Avant de redémarrer : vérifier que `/boot/photon.cfg` pointe vers le noyau installé (`photon_linux`, `photon_initrd`)
  et que `/lib/modules/<version>/` existe. Les pilotes disque/réseau/ext4 sont intégrés au noyau (`=y`), pas dans l'initrd.
- **Erreur tdnf `Error(1602) : No such file or directory`** avec tdnf 3.5.13 : causée par la ligne `snapshot=` de
  `/etc/yum.repos.d/photon-snapshot.repo` (le fichier de snapshot existe pourtant côté serveur : HTTP 200).
  Contournement : `sed -i 's/^snapshot=/#snapshot=/' /etc/yum.repos.d/photon-snapshot.repo`, mettre à jour d'abord
  `tdnf rpm rpm-libs rpm-plugin-systemd-inhibit tdnf-cli-libs libsolv libcap`, puis **réactiver** la ligne : le bogue
  disparaît avec tdnf 3.6.7. Sans snapshot, tdnf propose des versions plus récentes que celles prévues par la
  révision (ex. systemd 262.2 au lieu de 257.13) : lire la transaction avant de répondre `y`.
- Le code retour 141 de `tdnf check-update | head` est sans gravité (SIGPIPE).
- Docker 29 a relevé la version minimale d'API (1.44), puis une version 29.x l'a rabaissée à 1.40. **Non vérifié** :
  si les agents Portainer 2.33.2 sont concernés. Mettre à jour serveur et agents ensemble.

## À faire (ordre suggéré)

1. **Importer le contenu de `docker-stacks`** dans ce dépôt : `scripts/`, `MIGRATION.md`, `renovate.json`,
   `Infra/portainer`, et les stacks absentes ici (`Tools/unifi`, `Tools/qbittorrent-vpn` (Gluetun),
   `Games/ProjectZomboid`, `Games/Minecraft/MineOS`, `Games/_archive/Barotrauma-Phil`). **Fusionner, ne pas
   remplacer** : pour les stacks déjà ici, garder le chemin existant et n'y reporter que ce qui manque.
2. **Compléter les variables d'environnement** des squelettes importés (chaque `# TODO`). Source : éditeur de stack
   dans Portainer, ou `scripts/dump-env.sh <conteneur>`.
3. **Sauvegardes avant tout** (voir `MIGRATION.md` §9), puis phases 1 à 5 de `MIGRATION.md` : stacks sans données à
   migrer, Pi-hole et qBittorrent (dossiers `/data/compose/60` et `/87` vers volumes nommés), NPM, UniFi, un seul Portainer.
4. **Mettre à jour shangrila et pogrom** seulement si elles restent en service avant leur retrait.
5. **Ménage** : volumes orphelins (`azerothcore-wotlk-01_*`, `archqbittorrent-vpn*`, 6 volumes à hash sur diaspola,
   `unifi-controller_*` sur pogrom), conteneurs arrêtés, ancienne image `portainer/portainer-ce:latest`,
   fichiers d'essai `Games/Satisfactory/_docker-compose.yml` et `common-docker-compose.yml` (vérifier d'abord
   qu'aucune stack Portainer ne les utilise ; `common` déclare les volumes `satisfactory-01-*`).

## État des compose de ce dépôt (écarts avec les décisions)

| Fichier | Écart |
|---|---|
| `Tools/audiobookshelf` | volumes `audiobooks-config/-metadata` sans `name:` → nom réel préfixé par la stack (à relever avec `docker volume ls`) avant `external: true` ; image `:edge` |
| `Tools/nginx-proxy-manager` | `./data`, `./letsencrypt` (chemins relatifs, tourne encore sur shangrila) ; `secrets.env` local contient des variables MySQL alors que le compose utilise SQLite |
| `Tools/pihole` | `./etc-pihole` relatif (`/data/compose/60`) ; dépend du réseau externe `nginx-proxy-manager_default` |
| `Tools/porkbun-ddns` | variables `APIKEY` / `SECRETAPIKEY` à saisir dans Portainer |
| `Tools/Traefik` | essai, non tranché (voir plus haut) ; mot de passe basicauth de test en clair dans les labels |
| `Games/Minecraft/Servers-Ben` | pas de `restart:` ; nom de service `minecraft-Ben-01` (majuscule) |
| `Games/Subnautica-Nitrox` | `TZ: Etc/GMT-5` signifie UTC**+5** (signe POSIX inversé) ; probablement `America/Toronto` voulu |
| Tous | images `:latest`, pas encore épinglées par digest |

## Problèmes ouverts (non résolus)

- **`porkbun-ddns` est en boucle de redémarrage** (`Restarting (1)`), alors qu'il tournait au premier audit. Lire
  `docker logs porkbun-ddns --tail 30` avant de redéployer. **Piste** : le commit `800ecee` a retiré `APIKEY` et
  `SECRETAPIKEY` du compose ; une variable de stack Portainer n'arrive dans le conteneur que si le compose la
  référence (`${APIKEY}`). Corrigé sur `chore/centralisation-homelab`, à confirmer par les logs.
- **`minecraft-ben-01-minecraft-Ben-01-1`** s'est arrêté avec le code 255 il y a ~2 mois : lire les logs avant de le
  redéployer. Deux volumes existent (`minecraft-Ben-01` utilisé par la stack, `minecraft-ben-01` ancien) : comparer.
- **UniFi** : la version exacte du contrôleur est inconnue (`UNIFI_TAG` à renseigner), Mongo reste en 3.6 (ancien,
  ne pas changer pendant la migration). Les équipements pointent vers l'IP de pogrom : réutiliser cette IP ou régler
  « Inform Host ».
- **Pi-hole** : on ne sait pas s'il sert de DNS à tout le réseau (si oui, coupure à chaque redémarrage de diaspola).
- **MineOS** : IP du conteneur à relever (`MINEOS_IP`), réseau macvlan `minecraft_default` (parent `eth0`,
  192.168.0.0/24) à recréer à la main en cas de reconstruction. Réglages ESXi du groupe de ports (promiscuous,
  forged transmits) non vérifiés.

## Sauvegardes (point sensible)

- **Existant** : `backup-satisfactory.sh`, cron `0 3 * * *`, miroir `rsync -a --delete` de
  `/var/lib/docker/volumes/satisfactory-*/_data/saved` vers `/mnt/backups_satisfactory/<serveur>`. Défaut : le
  `--delete` propage aussi une suppression ou une corruption. **Rien d'autre n'est sauvegardé.**
- **Remplaçant** : `scripts/backup-snapshots.sh` (instantanés datés avec `rsync --link-dest`, rétention `KEEP=30`,
  garde-fou `.backup-target`, code retour non nul si une cible obligatoire manque), configuré par
  `scripts/backup-targets.conf`. Les cibles préfixées par `?` sont facultatives.
- **Non vérifié** : le script n'a été testé qu'avec un faux `rsync` (le vrai n'était pas installé). Les liens
  physiques et le comportement face aux suppressions n'ont **pas** été validés. Lancer à la main une première fois.
- **Inconnues à demander** : où pointe `/mnt/backups_satisfactory` (disque de la VM ? NAS ?) ; le dossier `saved`
  existe-t-il pour les serveurs `robtme` (stack Mario) ; la destination accepte-t-elle les liens physiques (CIFS parfois non).
- Compléments à prévoir : copie hors VM et hors NAS source (restic, autre machine) pour mondes de jeu et UniFi,
  sauvegarde des VMs dans ESXi, sauvegarde Portainer (*Settings → Backup*), test de restauration.
- Reconstruction à zéro : les volumes `external` doivent exister avant le déploiement. Les volumes CIFS `DS920-*`
  (identifiants hors Git) et le réseau macvlan sont à recréer à la main.

## Garde-fous (ne pas faire)

- Pas de `docker volume prune`, pas de suppression de volume ou de dossier `/data/compose/*` avant 2 à 3 semaines
  de fonctionnement stable. Un volume « dangling » peut contenir le monde d'un serveur arrêté.
- Ne jamais cocher la suppression des volumes en retirant une stack dans Portainer.
- Pas de secrets, clés API ni mots de passe dans Git ni dans les logs collés. Ne pas lire le contenu des
  `secrets.env` locaux (noms de variables seulement).
- Pas de `tdnf update -y` à l'aveugle ; pas de redémarrage sans snapshot ESXi et sans avoir vérifié `/boot/photon.cfg`.
- Ne pas mettre à jour Mongo 3.6 ni UniFi pendant la migration (même version, même image).
- Ne pas déplacer/renommer un compose déployé, ni supprimer une branche suivie par Portainer, sans repointer la stack.
- Les compose n'ont **pas** été validés avec `docker compose config` : le faire avant tout déploiement.

## Arborescence

```
Games/
  Minecraft/Servers-Ben/          server-01-docker-compose.yml
  Satisfactory/Servers-{Mario,Chef,Enfants,JC}/   *-docker-compose.yml
  Satisfactory/_docker-compose.yml, common-docker-compose.yml   (essais, voir Ménage)
  Subnautica-Nitrox/Servers-Phil/ server01-docker-compose.yml
Tools/
  audiobookshelf/  nginx-proxy-manager/  pihole/  porkbun-ddns/  Traefik/
  _archive/arch-qbittorrentvpn/   (remplacé par qBittorrent + Gluetun)
```

Ports Satisfactory : Mario 7901-7909, JC 7911-7919, Chef 7921-7929, Enfants 7931-7939
(port de messagerie = port de jeu + 1000).
