# Contexte du projet : homelab Docker (ESXi + Photon OS + Portainer)

Ce dépôt (`docker-files`) est **la source de vérité unique** de toutes les stacks et conteneurs du homelab.
Il résume des semaines de travail préalable (projet Claude « HomeLab - Docker »). Réponds en français.
Ne devine pas ce qui est marqué « non vérifié » : demande-le à l'utilisateur.

## Échéances (à signaler à l'utilisateur dès le début d'une session après la date)

| Au plus tôt | Action | Préalable |
|---|---|---|
| **2027-01-09** | Supprimer les volumes `minecraft-Ben-01`, `minecraft-ben-01`, `minecraft-01`, `subnautica-phil-config-01`, `subnautica-phil-gamefiles-01` (`docker volume rm`, un par un) | stacks minecraft-ben-01 et subnautica-phil **supprimées le 2026-12-19** (Portainer, volumes conservés ; anciens conteneurs `minecraft-01` et `minecraft-ben-01` supprimés) ; archives `.tgz` **faites et vérifiées le 2026-12-19** (gzip -t OK ; minecraft-ben-stack 747 fichiers, minecraft-ben-ancien 287, minecraft-01 498, subnautica-phil-config 31) dans `Backups_Docker/docker/archives/` (`/mnt/backups_docker/docker/archives`, déplacées depuis `sources` le 2026-12-29) (sauf gamefiles, non archivé : installation du jeu, confirmé inutile) |
| **2027-01-10** | Supprimer les volumes `zomboid-01` et `zomboid_gamefiles` (`docker volume rm`, un par un) | Zomboid retiré le 2026-12-20 (décision de l'utilisateur ; conteneur `zomboid01`, lancé en `docker run`, **supprimé le 2026-12-20** sans `-v`, volumes vérifiés présents) ; archive `zomboid-01-2026-12-20.tgz` **faite et vérifiée le 2026-12-20** (gzip -t OK ; 54 Mo, 8969 entrées dont 8946 sous `Saves/`) dans `Backups_Docker/docker/archives/`, sans `Logs/` (14 Go de logs de la boucle) ; gamefiles non archivé (installation du jeu) |
| **2027-01-11** | Supprimer le volume `mineos-01` (`docker volume rm`) puis le réseau macvlan `minecraft_default` (`docker network rm`) | MineOS retiré le 2026-12-21 (décision de l'utilisateur ; conteneur `Mineos-01`, lancé en `docker run`, **supprimé le 2026-12-21** sans `-v`, volume et réseau vérifiés présents) ; archive `mineos-01-2026-12-21.tgz` **faite et vérifiée le 2026-12-21** (gzip -t OK ; 605 Mo, volume de 671 Mo, mondes MinecraftBen2024 et ServerBen2024) dans `Backups_Docker/docker/archives/` |
| **2027-01-11** | Supprimer l'ancien dossier `/data/compose/87` (ancienne stack arch-qbittorrent, éditeur web) | stack recréée depuis Git le 2026-12-21, config copiée dans `qbittorrent_config` (56 Mo des deux côtés) ; vérifier d'abord que qBittorrent tourne bien depuis le volume (`docker inspect arch-qbittorrent`, montages) |
| **2027-01-12** | Supprimer l'ancien dossier `/data/compose/60/Tools/pihole/etc-pihole` (ancienne stack pihole, montage relatif) | pihole basculée sur `main` le 2026-12-22, données copiées dans `pihole_etc` (137 Mo / 136 Mo) ; vérifier d'abord que pihole monte bien `pihole_etc` (`docker inspect pihole`, montages) |
| **2027-01-12** | Sur shangrila : supprimer la stack `nginx-proxy-manager` (Portainer, sans les volumes) et `/data/compose/68`, puis éteindre la VM (garder un snapshot) | NPM migré sur diaspola le 2026-12-22 (volumes `npm_data` 7,0 Mo, `npm_letsencrypt` 196 Ko), redirections 80/443 du routeur vers .65, stack de shangrila arrêtée ; certificat `*.home.zetegenia.ca` **renouvelé par le NPM de diaspola le 2026-12-23** (valable jusqu'au 2027-03-23, vérifié), test depuis Internet (4G) fait le 2026-12-23 |
| **2027-01-12** | Sur pogrom : supprimer la stack `unifi_controller_stack` (Portainer, **sans** cocher les volumes), puis ses volumes `unifi_controller_stack_*` et `/data/compose/11` ; ou simplement éteindre/remonter pogrom (décision 1 révisée) | UniFi migré sur diaspola le 2026-12-22, ancienne stack arrêtée le même jour ; sauvegardes automatiques `.unf` vérifiées dans `unifi_backup` sur diaspola le 2026-12-24 |
| **2027-01-19** | Supprimer les volumes `audiobookshelf-01_audiobooks-config` et `audiobookshelf-01_audiobooks-metadata` (`docker volume rm`, un par un) | Audiobookshelf retiré le 2026-12-29 (décision de l'utilisateur : peu utilisé, hors service) ; stack à supprimer dans Portainer **sans** les volumes, Proxy Host NPM `audiobookshelf.home.zetegenia.ca` à retirer ; **pas d'archive** (décision : aucune donnée utile) ; compose dans `Tools/_archive/audiobookshelf/` |

Après chaque action faite : la retirer de ce tableau.

## Infrastructure

- Hôte ESXi 7.0 (fin de support depuis oct. 2025 ; migration vers 8.0 à prévoir à terme).
- 3 VMs Photon OS 5.0, Docker, noyau `-esx`, démarrage UEFI. Réseau 192.168.0.0/24, passerelle 192.168.0.1.
- NAS Synology à 192.168.0.60 (partages `media` et `sources`), monté en CIFS dans les volumes Docker
  `DS920-Media` et `DS920-Sources`. Rempli à 91 % : prévoir la place avant d'y écrire des sauvegardes.

| VM | Rôle actuel | État |
|---|---|---|
| **diaspola** (hostname `photon-machine`) | jeux, qBittorrent+Gluetun, Pi-hole, UniFi, DDNS, Portainer | **À jour** |
| **shangrila** | agent Portainer 2.33.2 seulement (NPM migré sur diaspola le 2026-12-22, stack arrêtée) | Docker 23.0.2 ; à éteindre après l'échéance |
| **pogrom** | agent Portainer 2.33.2 ; ancien serveur Portainer (conteneur `Portainer`, port 9000) **arrêté le 2026-12-23** (`--restart=no`, conservé) ; UniFi migré sur diaspola le 2026-12-22, ancienne stack arrêtée | Docker 23.0.2, MAJ en attente ; futur 2e hôte (décision 1 révisée) |

### diaspola : conteneurs (audit du 2026-12-17)
Satisfactory ×9 en service le 2026-12-29 (4 stacks : Mario ×3, Chef ×3 dont `satisfactory-1.2`, Enfants ×2, JC ×1 ; mario-05 retiré, volume conservé ; image `robtme/satisfactory-server:v1.10.0` partout, déployée le 2026-12-29 ; nouveau nom de `wolveix/...`, même projet),
Zomboid (retiré le 2026-12-20), Subnautica Nitrox, Minecraft Ben, MineOS (macvlan, retiré le 2026-12-21), qBittorrent+Gluetun, Pi-hole, Audiobookshelf (retiré le 2026-12-29),
porkbun-ddns, Portainer. Anciens conteneurs arrêtés : barotrauma-phil-01, minecraft-01, minecraft-ben-01.
Images : toutes épinglées par digest depuis le 2026-12-23.


## Décisions prises

1. **Tout consolider sur diaspola** (NPM, UniFi, un seul Portainer). Shangrila et pogrom seront vidées puis
   éteintes, conservées intactes 2 à 3 semaines. Risque connu : diaspola devient un point unique (Pi-hole inclus) ;
   planifier les redémarrages hors des heures d'usage.
   **Révisé le 2026-12-21** : à terme, **deux hôtes Docker** (diaspola + pogrom, gardée ou remontée sous le même nom,
   même configuration que diaspola) pour mettre à jour un hôte à la fois et basculer les stacks. D'abord la
   consolidation sur diaspola ; le multi-hôte sera revu après (voir Projets futurs). D'ici là, garder les choix
   compatibles : noms DNS `*.int.zenobia.ca` plutôt qu'IP, données en volumes nommés.
2. **Git comme source de vérité** (ce dépôt), stacks déployées par Portainer (*Add stack → Repository*), nom de
   stack identique à celui d'aujourd'hui.
3. **Volumes nommés, tous `external: true`** : un volume manquant doit faire échouer le déploiement, jamais
   démarrer à vide. **Pas de chemins relatifs** (`./data`) : ils dépendent de l'ID de stack Portainer.
4. **Secrets hors de Git** : `${VARIABLE}` dans les compose, valeurs saisies dans Portainer, `.env.example` versionné.
   Le `.gitignore` bloque `*.env`, `.env*` (sauf `.env.example`), `secrets/`, `acme.json`, `*.key`, `*.pem`.
   Source de vérité : **KeePass**, une entrée par stack avec un attribut protégé `Environment` (bloc `NOM=valeur`)
   collé dans Portainer (*Advanced mode*). Aucun fichier de secrets sur disque. Détails : README « Gestion des secrets ».
5. **Images épinglées par digest** (`scripts/running-digests.sh`), mises à jour proposées par Renovate ; serveurs
   de jeu : approbation manuelle.
6. **Port 8080** : qBittorrent (via Gluetun) passe à `QBT_WEBUI_PORT=8081` avant de déployer UniFi, qui en a besoin.

7. **Reverse proxy : Nginx Proxy Manager** (décision du 2026-12-19). Traefik est réservé à un autre projet :
   retiré de ce dépôt, récupérable via `git show pre-migration-2026-12:Tools/Traefik/docker-compose.yml`
   (tag à créer, MIGRATION.md §11 G1).
8. **Git : toutes les stacks suivent `refs/heads/main`** ; tags `deploy-AAAA-MM-JJ` comme points de retour ;
   **Déploiement automatique** (2026-12-29) : polling toutes les 5 min sur la source Portainer `docker-files`, pour **toutes**
   les stacks Git : **fusionner une PR = la déployer** (jeux et UniFi : fusionner hors des heures d’usage). Plan de bascule : MIGRATION.md §11.
9. **Chemins des compose déjà déployés conservés** (`servers-docker-compose.yml`, etc.) pour permettre la bascule
   sur place ; les nouvelles stacks utilisent `docker-compose.yml`.
10. **Minecraft Ben et Subnautica Phil retirés** (décision du 2026-12-19) : compose déplacés dans `Games/_archive/`,
    stacks à supprimer dans Portainer après archive des volumes, volumes gardés 2 à 3 semaines (MIGRATION.md §8).

## Git et déploiement

- `main` : branche de référence. Le 2026-12-19, `feature/infra-traefik-ddns` (branche de test qui servait au
  déploiement) y a été fusionnée en fast-forward ; `satisfactory-poc` y était déjà incluse.
- **Inventaire Portainer (2026-12-19)** : satisfactory-chef-01, -enfants-01 et -jc-01 suivent `refs/heads/satisfactory-poc`
  (même contenu que l'ancien état, sans `satisfactory-1.2`) ; satisfactory-mario n'est pas liée à Git (éditeur web,
  `/data/compose/37`). Le conteneur `satisfactory-1.2` porte l'étiquette de la stack Chef mais n'est dans aucun compose
  de `satisfactory-poc` : ajouté hors Git. La fusion de la PR #2 n'a rien redéployé : les redémarrages Satisfactory du
  2026-12-19 venaient d'ailleurs (Zomboid, hors stack, a redémarré en même temps) et la panne DNS les a bloqués.
  subnautica-phil, audiobookshelf-01, pihole, porkbun-ddns, minecraft-ben-01 suivent `feature/infra-traefik-ddns`
  (contenu déployé = tête de la branche = tag `pre-migration-2026-12`).
  arch-qbittorrent : **recréée depuis Git le 2026-12-21** (volumes `qbittorrent_config` et `gluetun_data`, interface sur 8081,
  VPN PIA par Montréal (`VPN_REGION=CA Montreal`, sans accent : « CA Montréal » fait boucler gluetun), port redirigé
  transmis à qBittorrent ; redirection de port du routeur UniFi inutile derrière le VPN, à retirer). Ancien dossier `/data/compose/87` conservé, à supprimer
  au plus tôt le 2027-01-11.
  **pihole basculée sur `main` le 2026-12-22** (données copiées de `/data/compose/60/Tools/pihole/etc-pihole` vers
  `pihole_etc`, 137 Mo, ancien dossier conservé ; réseau `proxy`) ; **`feature/infra-traefik-ddns` supprimée le
  2026-12-22** (local et `origin`), historique gardé par le tag `pre-migration-2026-12`. **Toutes les stacks Git de
  diaspola suivent `main`.** Ne pas déplacer ni renommer
  un compose déjà déployé : Portainer référence le chemin exact (ex. `/data/compose/37/Games/Satisfactory/...`).
  Pour repointer une stack : *Stack → Editor → Repository reference* = `refs/heads/main`.
- **Satisfactory sur `main`** : Chef et Enfants redéployées depuis `main` le 2026-12-20 vers 02:50 UTC (déduit des
  conteneurs : `stop_grace_period` 60 s, propre à `main` ; `satisfactory-1.2` recréé depuis son propre service,
  même volume, `STEAMBETA=true`) ; JC basculée le 2026-12-21 (vérifié : healthy, jeu 1.2.6, image locale `:latest`
  `6466a56…` au lieu de celle de 2025-09). Chef et Enfants confirmées sur `main` dans Portainer par l'utilisateur.
  **`satisfactory-poc` supprimée le 2026-12-21** (local et `origin`) ; son historique est gardé par le tag annoté
  `archive/satisfactory-poc` (`967da63`). Le tag `pre-migration-2026-12` (`ac4a596`, « Added SatisfactoryPlus ») garde
  celui de `feature/infra-traefik-ddns`.
- **satisfactory-mario recréée depuis Git le 2026-12-21** (ancienne stack de l'éditeur web supprimée sans ses volumes ;
  nouvelle stack Repository, `refs/heads/main`, `/data/compose/88`) : mario-01/02/03 healthy, mêmes volumes, ports et image
  (`robtme` `7f56a075…`). Conteneur `satisfactory-mario-05` supprimé avec l'ancienne stack (volume conservé, §8).
  Un redémarrage de mario-02 au premier lancement : erreur passagère steamcmd « Missing configuration », réussi au 2e essai.
  **Les 4 stacks Satisfactory suivent `main`.**
- Travail en cours sur des branches `chore/...` ou `feature/...`, fusionnées dans `main` par PR.
- Valider tout compose avant de pousser : la commande de MIGRATION.md §11 G2 sur diaspola (le plugin `docker compose`
  n'est pas installé sur Photon OS : elle utilise l'image `docker:cli`). Docker n'est pas
  installé sur le poste Windows de l'utilisateur : le faire sur diaspola ou dans un conteneur).

## Ce qui est fait

- **Photon OS de diaspola** : noyau 6.12.122, Docker 29.8.0, tdnf 3.6.7, rpm 6.1.1. `tdnf check-update` ne propose plus rien.
- **Portainer de diaspola** : 2.45.6 (image épinglée, mise à jour le 2026-12-29), conteneur recréé en `docker run` (ports 8000 et 9443,
  `--restart=always`, volume `portainer_data`). Ancien conteneur `portainer-old` supprimé. **Seul Portainer** depuis le 2026-12-23 (gère shangrila et pogrom par agents ; sauvegarde faite le 2026-12-23, NAS + mot de passe dans KeePass). Mise à jour : en-tête de `Infra/portainer/docker-compose.yml`.
- **Dépôt `docker-stacks`** (généré dans le projet Claude) **fusionné dans ce dépôt le 2026-12-19** : scripts,
  `MIGRATION.md`, `renovate.json`, stacks UniFi, qBittorrent+Gluetun, Zomboid, MineOS, Barotrauma (archive),
  `Infra/portainer`. Pour les stacks qui existaient déjà ici : structure des squelettes (`external`,
  `stop_grace_period`, en-têtes) + variables d'environnement réelles de l'ancien compose. `/opt/docker-stacks`
  renommé `/opt/docker-files` dans les scripts et la doc.
- **Script de sauvegarde** `scripts/backup-volumes.sh` (voir « Sauvegardes »).
- **Hygiène du dépôt** : `.gitignore` / `.gitattributes` (LF), secrets porkbun-ddns en `${APIKEY}` /
  `${SECRETAPIKEY}`, ancien `arch-qbittorrentvpn` dans `Tools/_archive/`, Traefik et fichiers d'essai Satisfactory
  retirés. Historique Git vérifié : aucune vraie clé commitée.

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
- **`systemd-resolved` désactivé après la mise à jour** (constaté le 2026-12-19 sur diaspola) : `/etc/resolv.conf` est
  un lien vers `../run/systemd/resolve/stub-resolv.conf`, qui pointait dans le vide. Symptômes : les conteneurs sur un
  réseau de stack (DNS interne `127.0.0.11`) obtiennent `SERVFAIL` / « Temporary failure in name resolution »
  (Steam « Connecting anonymously… Retrying », porkbun-ddns en boucle) ; le réseau `bridge` par défaut marche encore
  (repli Docker sur 8.8.8.8), ce qui masque le problème. Les conteneurs déjà démarrés ne le voient qu'au redémarrage.
  Correctif : `systemctl enable --now systemd-resolved`. Vérifier après chaque mise à jour et redémarrage :
  `systemctl is-active systemd-resolved` et
  `docker run --rm --network <stack>_default busybox nslookup steamcdn-a.akamaihd.net`.
- **`cifs-utils` disparu** (constaté le 2026-12-21, absent depuis au moins le redémarrage du 2026-09-22) : le montage fstab
  du NAS de sauvegarde échoue en silence (`nofail`), les volumes Docker `DS920-*` montent quand même (le noyau reçoit
  l'utilisateur et le mot de passe directement), ce qui masque le problème. Vérifier après chaque mise à jour et redémarrage :
  `rpm -q cifs-utils`, `systemctl --failed`, `findmnt /mnt/backups_docker`.
- **Liste de serveurs de gluetun périmée** (constaté le 2026-12-21, image du 2026-12-01) : serveurs PIA de Montréal
  injoignables (« TLS key negotiation failed »), redirection de port en échec à Toronto (« certificate is valid for
  Server-…-8a, not Server-…-4a »). Correctif : volume `gluetun_data:/gluetun`, mise à jour manuelle
  `gluetun update -providers "private internet access" -minratio 0.5` (le défaut 0.8 refuse la mise à jour dès que PIA
  retire des serveurs ; elle réussit sans rien afficher, vérifier la date des fichiers de `/gluetun/servers/`), puis
  `UPDATER_PERIOD=24h` et `UPDATER_MIN_RATIO=0.5`.
- **Conteneurs anciens sur `bridge` restés en `nameserver 127.0.0.53`** (zomboid01, constaté le 2026-12-20) : leur
  `/etc/resolv.conf` garde le stub de l'hôte, injoignable depuis le conteneur, et **Docker le réécrit à chaque
  démarrage** (le corriger à la main via `docker exec` ne tient pas). Un conteneur neuf sur `bridge` reçoit 8.8.8.8 et
  marche. Correctif : recréer le conteneur (idéalement en stack, DNS interne `127.0.0.11`). Contrôle :
  `docker exec <c> sh -c 'cat /etc/resolv.conf; getent hosts steamcdn-a.akamaihd.net || echo DNS-KO'`.
- **`init: true` casse les images anciennes sur diaspola** (constaté le 2026-12-21 avec `jacobalberty/unifi` 9.5.21) :
  le `docker-init` fourni par Photon (Docker 29) est lié à glibc 2.34 ; une image dont la glibc est plus ancienne
  boucle sur « /sbin/docker-init: … GLIBC_2.34 not found ». Retirer `init: true` (ou utiliser un init de l'image).
- **NPM et le réseau `proxy`** (constaté le 2026-12-22) : un service sur le même réseau Docker que NPM (`proxy` :
  pihole, unifi) n'est **pas** joignable par `192.168.0.65:<port publié>` depuis NPM (pas de *hairpin* sur un même
  bridge : la connexion reste bloquée). Dans NPM, le viser par **nom de conteneur et port interne**
  (`https://pihole:443`, `https://unifi-controller-1:8443`). Les services sur un autre réseau
  (qbittorrent, portainer) restent visés par `192.168.0.65:<port>`.
- **Portainer 2.45 : le polling GitOps se règle sur la source**, plus sur la stack (*App Delivery → Sources → docker-files →
  Polling*) ; il vaut pour toutes les stacks de la source. Une 2e source sur la même URL est refusée (« same URL and
  credentials »). Il était **désactivé** : porkbun-ddns, censée être en GitOps auto, tournait encore le commit du 2026-12-19
  et Chef/Enfants/JC l’image `wolveix:latest` d’avant l’épinglage. Activé le 2026-12-29 (5 min) après avoir tout aligné sur
  `main`. Contrôle : page de la stack, *Commit* = tête de `main` ; `docker ps` (image avec tag et digest).
- **Un *Pull and redeploy* Portainer prend 1 à 2 minutes** : vérifier après le message de succès, pas avant (l’ancien
  conteneur tourne encore pendant le téléchargement de l’image).
- **NPM ne recharge pas nginx après un renouvellement automatique** (constaté le 2026-12-23, NPM 2.13.5) : certbot
  réussit (« all renewals succeeded », nouveau `certN.pem` dans `npm_letsencrypt`), mais nginx sert l'ancien certificat
  jusqu'au rechargement. Après chaque renouvellement (tous les 60 jours environ ; prochain vers le 2027-03-01) :
  `docker exec nginx-proxy-manager-app-1 nginx -s reload` (ou *Save* sur une fiche Proxy Host), puis contrôle
  `echo | openssl s_client -connect 192.168.0.65:443 -servername unifi.int.zenobia.ca | openssl x509 -noout -dates`.
  **Un seul certificat générique** : `*.int.zenobia.ca` (`npm-2`, émis le 2026-12-31, expire le 2027-03-31), DNS-01 Porkbun,
  clé API « NPM ». Les certificats `*.home.zetegenia.ca` (ancien `npm-1` et son remplaçant) ont été supprimés le 2026-12-31.
  L’émission prend environ 10 min (propagation Porkbun) et certbot n’accepte **qu’une demande à la fois** (« Another
  instance of Certbot is already running » : attendre, ne pas relancer).
- Docker 29 a relevé la version minimale d'API (1.44), puis une version 29.x l'a rabaissée à 1.40. **Non vérifié** :
  si les agents Portainer 2.33.2 sont concernés. Mettre à jour serveur et agents ensemble.

## À faire (ordre suggéré)

1. **Inventaire Portainer** (MIGRATION.md §11 G0) : branche et chemin suivis par chaque stack, GitOps, variables.
2. **Variables d'environnement** : faites (qbittorrent-vpn et pihole, images épinglées, le 2026-12-21/22 ; unifi le
   2026-12-22). Images de toutes les stacks épinglées par digest le 2026-12-23 (Satisfactory, audiobookshelf, porkbun-ddns).
3. **Sauvegardes avant tout** (voir `MIGRATION.md` §9) : **en place le 2026-12-24** (`backup-volumes.sh`, cron, restauration testée) ; copie hors site par Hyper Backup validée le 2026-12-29. **Migration terminée le 2026-12-23** : Pi-hole
   et qBittorrent (volumes nommés), UniFi, NPM (2026-12-22), Portainer unique (2026-12-23, MIGRATION.md §7).
3b. **Redirections de ports du routeur** : revues le 2026-12-27 (voir « Redirections de ports »). 6281 gardé, à fermer avec Tailscale (Projets futurs) (NAS distant qui
   sauvegarde vers le DS920, confirmé le 2026-12-28).
4. **Mettre à jour shangrila et pogrom** seulement si elles restent en service avant leur retrait.
5. **Ménage** : volumes orphelins (`azerothcore-wotlk-01_*`, `archqbittorrent-vpn*`, 12 volumes à hash sur diaspola (6 à l'audit),
   `unifi-controller_*` sur pogrom), conteneurs arrêtés, ancienne image `portainer/portainer-ce:latest`,
   volume `satisfactory-mario-05` (test retiré du compose), volumes `satisfactory-01-*` s'ils existent (créés par l'ancien `common-docker-compose.yml` d'essai, retiré).

## Points d'attention dans les compose

| Fichier | Point |
|---|---|
| `Tools/nginx-proxy-manager` | sur diaspola depuis le 2026-12-22 (volumes `npm_data`/`npm_letsencrypt`) ; **hôtes `.int`** (2026-12-31, certificat `*.int.zenobia.ca`, Access List « Deny Internet », Block Common Exploits, Websockets, sans cache) : `portainer.int` → `https://192.168.0.65:9443`, `unifi.int` → `https://unifi-controller-1:8443`, `pihole.int` → `https://pihole:443` (**interface sous `/admin/`** ; la racine redirige vers `/admin/`, constaté le 2027-01-01), `qbittorrent.int` → **`http`**`://192.168.0.65:8081` (qBittorrent ne parle que HTTP : en `https`, NPM répond 502 « peer closed connection in SSL handshake », corrigé le 2027-01-01), `plex.int` → `192.168.0.60:32400` (401 à la racine sans jeton : normal, interface sous `/web`), `esx01.int` → `https://192.168.0.22:443`, `ds920-01.int` → `https://192.168.0.60:5001` ; **schéma = celui du service lui-même**, pas celui du navigateur ; en cas de 502, lire `/data/logs/proxy-host-<N>_error.log` dans le conteneur NPM ; contrôle de tous les hôtes depuis le poste : `curl.exe -s -o NUL -w "%{http_code}" https://<nom>.int.zenobia.ca/` ; **plus aucun hôte `home.zetegenia.ca`** (supprimés le 2026-12-31 ; `plex.home` n'avait pas d'Access List : il était public) ; contrôle : `docker exec nginx-proxy-manager-app-1 sh -c 'for f in /data/nginx/proxy_host/*.conf; do echo "== $f"; grep -E "server_name|ssl_certificate |allow|deny" $f \| sort -u; done'` (chaque hôte : `npm-2`, `allow 192.168.0.0/24`, `deny all`) ; services du réseau `proxy` visés par nom de conteneur (voir Leçons) ; le `secrets.env` local (ignoré par Git) contient des variables MySQL inutilisées (NPM est en SQLite) |
| `Tools/pihole` | volume `pihole_etc` (fait le 2026-12-22) ; mot de passe web conservé dans `pihole_etc` (`PIHOLE_PASSWORD` commenté) ; **enregistrements DNS locaux dans le compose** depuis le 2026-12-31 (`FTLCONF_dns_hosts`, `FTLCONF_misc_dnsmasq_lines` : non modifiables dans l’interface, ajout ou retrait par PR ; Pi-hole 2026.12 refuse `misc.dnsmasq_lines` par l’interface) |
| `Tools/porkbun-ddns` | `APIKEY` / `SECRETAPIKEY` obligatoires dans Portainer (le déploiement échoue sans elles) |
| `Games/Satisfactory/Servers-Chef` | `satisfactory-1.2` (port 7951) : variables confirmées par `docker inspect`, **`STEAMBETA=true`** (branche expérimentale) ; recréé depuis `main` le 2026-12-20 (fait) |
| Tous | images en `nom:version@sha256:…` (jamais de digest seul : Renovate le lit comme `latest`) ; **Renovate actif** depuis le 2026-12-23 (Mend, *Silent mode* désactivé ; Dependency Dashboard = issue #28) : jeux et UniFi en approbation manuelle, Mongo limité à 3.6, UniFi plafonné à 10.6, PR le lundi avant 6 h, aucune fusion automatique ; **toute PR fusionnée est déployée par le polling Portainer (≤ 5 min)** ; dans le Dashboard, les cases ne suivent pas l’ordre attendu : lire le libellé avant de cocher (PR UniFi v10 créée par erreur le 2026-12-29, fermée) ; première vague appliquée le 2026-12-29 (NPM 2.17.1, Pi-hole 2026.12.0, Portainer 2.45.6, gluetun, bash, porkbun, Satisfactory v1.10.0 partout) |

## Problèmes ouverts (non résolus)


- **`porkbun-ddns` en boucle de redémarrage** : logs du 2026-12-19 = « Temporary failure in name resolution »,
  causé par `systemd-resolved` désactivé (voir Leçons). Corrigé côté hôte. **Résolu** : stack basculée sur `main`
  le 2026-12-19 avec la nouvelle image ; enregistrement A de home.zetegenia.ca à jour (DDNS passé à `home.zenobia.ca` le 2026-12-31).
  `APIKEY` / `SECRETAPIKEY` en variables Portainer (source : KeePass).
- **UniFi : migré sur diaspola le 2026-12-22** (stack `unifi`, Repository `refs/heads/main`, volumes `unifi_*`,
  sauvegarde `.unf` restaurée). Contrôleur **9.5.21** : `jacobalberty/unifi@sha256:e21d932b…` (ex-`:latest` du
  2025-10-14), Mongo `mongo:3.6@sha256:146c1fd9…` (3.6.23) : ne pas changer pendant la migration.
  **Inform Host Override = `unifi.int.zenobia.ca`** (enregistrement local Pi-hole → **192.168.0.65**, **seul enregistrement `int.` de Pi-hole** avec `loktar.int.zenobia.ca` → .169 ; supprimé par erreur le 2026-12-22 avec les anciens noms en .66, USG « offline » le 2026-12-27, recréé le même jour : ne pas le retirer en faisant le ménage ; contrôle `docker exec pihole pihole-FTL --config dns.hosts`) : déplacer le
  contrôleur = changer cet enregistrement, rien sur les équipements. Après changement, l'USG peut garder une réponse
  vide en cache : `clear dns forwarding cache` (SSH sur l'USG). Équipements (tous en DHCP, DNS = USG) : USG-Pro-4
  (192.168.0.1, résolveur `127.0.0.1` = son dnsmasq), USW 16 PoE, Nano HD. Secours si un équipement perd le contrôleur :
  SSH sur l'équipement, `set-inform http://192.168.0.65:8080/inform` ; contrôle : `mca-cli-op info`.
  `config.gateway.json` versionné dans `Tools/unifi/`, copie active dans `sites/default/` du volume `unifi_data`.
  Le `.unf` **contient** ce fichier et l'Inform Host **tels qu'au moment de la sauvegarde** : après une restauration,
  revérifier les deux (le 2026-12-22, la sauvegarde restaurée datait d'avant le passage au nom : Inform Host revenu à
  .64, corrigé avant la bascule). Pas de *Force Provision* dans l'interface 9.5 : modifier un réglage de l'USG, ou
  appliquer à la main en SSH (`configure` / `set service dns forwarding options …` / `commit`, sans `save`).
  Ancien contrôleur sur pogrom : stack `unifi_controller_stack` (`/data/compose/11`) **arrêtée** le 2026-12-22, volumes
  `unifi_controller_stack_*` conservés (retour arrière : Pi-hole → .64 et redémarrer la stack).
- **Règle DNS local** (2026-12-31) : enregistrements dans le compose Pi-hole, modifiés par PR. Service web derrière NPM :
  aucun enregistrement (`*.int.zenobia.ca` → NPM), seulement un Proxy Host avec l'Access List
  « Deny Internet ». Machine ou service joint directement (jeu, SSH, NAS, hôte) : un enregistrement `nom.int.zenobia.ca` →
  IP par machine dans `FTLCONF_dns_hosts` ; un enregistrement précis l'emporte sur la ligne générique.
- **Pi-hole** : ne sert **pas** de DNS au réseau (DHCP = USG, « Auto ») ; seul le poste Windows l'utilise. Zone locale
  `int.zenobia.ca` dans Pi-hole (variables `FTLCONF_` du compose depuis le 2026-12-31, tout `*.int.zenobia.ca` → .65 = NPM), l’USG lui transmet seulement ce domaine
  (`server=/int.zenobia.ca/192.168.0.65`, `config.gateway.json`). Si Pi-hole tombe, seuls les noms `int.` cessent de
  répondre (dont l'inform UniFi : les équipements continuent de fonctionner).
  **`home.zetegenia.ca` retiré le 2026-12-31** (lignes Pi-hole et USG, hôtes NPM, certificat) : domaine gardé chez Porkbun,
  inutilisé dans le homelab. Un futur nom public (`home.zenobia.ca`) ne sera pas joignable depuis le LAN par l'adresse
  publique (l'USG ne fait pas de *hairpin NAT* : délai dépassé) : il faudra alors une ligne Pi-hole et une ligne USG,
  comme pour `int.`. Poste Windows : DNS 192.168.0.65
  puis 192.168.0.1 (pas 1.1.1.1 : Chrome, DNS sécurisé « par défaut de l'OS », passe alors par Cloudflare en DoH et
  contourne Pi-hole).
- **MineOS** : retiré le 2026-12-21 (voir Échéances). Le réseau macvlan `minecraft_default` (parent `eth0`) ne sert plus
  qu'à lui : à supprimer avec le volume. Les réglages ESXi du groupe de ports (promiscuous, forged transmits) deviennent sans objet.

## Redirections de ports (USG, état du 2026-12-31)

Liste lue en lecture seule : `docker exec unifi-mongo-1 mongo --quiet unifi --eval 'db.portforward.find({},{_id:0,name:1,enabled:1,proto:1,dst_port:1,fwd:1,fwd_port:1,src:1}).forEach(function(d){print(JSON.stringify(d))})'`.

| Nom | Ports (tcp+udp) | Cible | Note |
|---|---|---|---|
| Satisfactory-Ports | 7900-7960, 8900-8960 | .65 | jeu + messagerie de tous les serveurs (élargie le 2026-12-27 pour `satisfactory-1.2`, 7951/8951) |
| Plex | 32400 | NAS .60 | gardée |
| Synology Hyper Backup | 6281 | NAS .60 | Hyper Backup Vault : un NAS distant sauvegarde vers le DS920 (confirmé le 2026-12-28) ; source `any` (NAS distant sans IP fixe : pas de filtre possible dans l’USG ; pare-feu DSM limité au Canada (fait le 2026-12-28) ; à terme Tailscale, voir Projets futurs) |

Retirées le 2026-12-27 : 22, 873, 5000, 5001, 5005, 5006 vers le NAS (SSH, DSM et WebDAV exposés à Internet),
Synology-Web (9080 → 80 du NAS, HTTP), Subnautica (11000/udp, jeu retiré), Tarkov (6969 → .171).
Retirée le 2026-12-31 : Nginx-Proxy-Manager (80, 443 → .65) : plus aucun service web publié (tous les hôtes NPM en
« Deny Internet », `home.zetegenia.ca` abandonné) ; certificats en DNS-01, sans port 80. Enregistrements `home` et
`*.home` de `zetegenia.ca` supprimés chez Porkbun le même jour.
**Règle** : aucune redirection sans service publié derrière ; jamais d’interface d’administration (DSM, Portainer, UniFi,
Pi-hole, NPM 81) ni de SSH redirigée ; service web public : rouvrir 80/443 vers NPM, nom sous `home.zenobia.ca`, Access
List si besoin ; administration à distance par VPN (voir Projets futurs).

## Projets futurs (hors migration, à discuter un autre jour)

- **Domaine AD `zenobia.local`** (contrôleur de domaine `malano.zenobia.local` = 192.168.0.50, et .51 ; NAS DS920 = .60, adresse statique dans DSM (fait, vérifié le 2026-12-29), DNS = USG qui transmet `zenobia.local` aux contrôleurs) : ne sert plus qu'aux droits du NAS. Revoir la
  sécurité du NAS sans AD, puis retirer les 4 lignes `zenobia.local` / `fogel.diskstation.me` de `config.gateway.json`.
- **Domaines centralisés chez Porkbun** (fait ; signalé le 2026-12-29) : `zenobia.ca` transféré de whc.ca, serveurs de noms
  `*.ns.porkbun.com` vérifiés ; `zetegenia.ca` y était déjà. A de `zenobia.ca` = 149.56.225.6 : ancien hébergement whc, rien d’hébergé (confirmé le 2026-12-29) ; libre de changer.
  `int.zenobia.ca` reste une zone locale de Pi-hole (non publiée). *Opt In All Domains* activé dans Porkbun ; deux clés
  API : « porkbun-ddns » et « NPM ». **Un seul domaine utilisé dans le homelab : `zenobia.ca`** (décision du 2026-12-31) ;
  `zetegenia.ca` gardé dans le portefeuille, sans usage.
- **Accès depuis Internet** : `home.zenobia.ca` (DDNS, porkbun-ddns depuis le 2026-12-31) + CNAME par service, NPM avec Access Lists ; pour UniFi et
  Portainer, préférer un VPN (WireGuard) ou un tunnel (Tailscale, Cloudflare Tunnel).
- **Tailscale entre les deux Synology** (proposé le 2026-12-29) : réseau privé WireGuard, adresses `100.x` fixes, aucun port
  à ouvrir. But : fermer la redirection **6281** (NAS de la mère → DS920, Hyper Backup Vault, source `any` faute d’IP fixe)
  et, en sens inverse, le port ouvert chez la mère pour `Backup_ChezMaman`. Étapes : compte Tailscale (2FA), paquet
  Synology sur les deux NAS, *Disable key expiry* sur les deux, connexions **sortantes** activées sur le NAS de la mère
  (par défaut le paquet Synology ne laisse pas les applis DSM joindre une adresse `100.x` : commande SSH de la doc
  Tailscale pour Synology, à vérifier le moment venu), tâche Hyper Backup de la mère repointée vers l’adresse Tailscale du
  DS920 (mêmes versions, test), puis retrait de la redirection 6281 et de la règle pare-feu DSM. Gratuit (forfait
  personnel). Demande un accès admin au NAS de la mère (SSH). Suite possible : accès distant à Portainer/UniFi (projet
  ci-dessus) avec Tailscale sur le téléphone et un *subnet router* pour 192.168.0.0/24.
- **Deuxième hôte Docker** (décision 1 révisée) : pogrom gardée ou remontée (Photon 5 neuve recommandée), même
  config que diaspola. Pistes : 2 Pi-hole synchronisés (nebula-sync) + 2 lignes `server=/int.zenobia.ca/…` dans
  l'USG ; UniFi et NPM déplacés par copie de volumes (ou IP flottante keepalived/VRRP plus tard) ; script de
  déplacement de volumes dans `scripts/` ; un seul Portainer, agent sur l'autre hôte. Limite : même ESXi.
- **Renommer le dépôt `docker-files`** (en `homelab` par ex.) : gardé tel quel le 2026-12-28 (décision de l'utilisateur) ;
  à revoir à l'arrivée du 2e hôte ou du premier contenu hors Docker (ESXi, NAS, réseau, Tailscale). À corriger alors :
  URL de chaque stack Portainer (GitHub redirige l'ancien nom, mais plus si un dépôt est recréé sous ce nom), URL curl
  des scripts (en-têtes, MIGRATION.md §9), commande G2 (MIGRATION.md §11), doc ; Renovate suit seul. Le dossier local
  peut garder son nom (la mémoire de Claude Code est rangée selon son chemin).
- **WoW As Code** (proposé le 2026-12-31) : serveur World of Warcraft `loktar` (192.168.0.169, machine existante, éteinte ;
  nom local `loktar.int.zenobia.ca` dans Pi-hole depuis le 2026-12-31, ex-`loktar.home.zetegenia.ca` : changer le *realmlist*
  des clients). Deux pistes : serveur Windows décrit dans Git, ou nouvel essai
  Docker (AzerothCore ; volumes orphelins `azerothcore-wotlk-01_*` sur diaspola = ancien essai, à examiner avant le ménage).
  Le stream NPM `8085 → 192.168.0.169:8085` (voir Streams NPM) venait sans doute de là.
- **Stack multimédia** (demandée le 2026-12-31) : Sonarr (séries), Radarr (films), Jellyfin (lecture), Jellyseerr (demandes
  de films et séries par les utilisateurs ; fusionné avec Overseerr sous le nom Seerr, à vérifier au moment de le faire).
  À prévoir : Prowlarr (indexeurs, partagés par Sonarr et Radarr) ; qBittorrent existe déjà (derrière Gluetun, monte déjà
  `DS920-Media:/media` et `DS920-Sources:/sources`).
  **Téléchargements dans le partage `Media`** (décision du 2027-01-01) : sur Synology, chaque dossier partagé est un
  sous-volume, donc pas de lien physique de `Sources` vers `Media` (copie, place doublée, NAS à 91 %). Structure prévue :
  `Media/Torrents/{films,series}` (catégories qBittorrent de Radarr/Sonarr) à côté des bibliothèques existantes
  (`Media/Vidéos/…` et `Media/Souvenirs/…` pour Plex, inchangées ; dossiers de destination de Sonarr/Radarr sous `Vidéos`,
  noms à choisir). `Torrents` hors Hyper Backup (sélection par dossier dans `Media`). `Sources` garde le reste (~20 %, hors
  films et séries). Anciens téléchargements : ne pas déplacer à la main (torrents en partage), seulement par *Définir
  l'emplacement* dans qBittorrent ; les nouveaux vont dans `Media/Torrents`. **Préalables** : qBittorrent, Sonarr et Radarr
  montent **le même volume** `DS920-Media` au **même chemin** (un lien physique ne traverse pas deux points de montage) ;
  **liens physiques sur le montage CIFS : testés et fonctionnels le 2027-01-01** (SMB 3.0, `serverino` ; conteneur
  `alpine` sur `DS920-Media` : `ln` réussi, même numéro de fichier, 2 liens ; NFS inutile). **Corbeille du partage `Media`
  activée** : une suppression par SMB déplace le fichier dans `Media/#recycle/` (le lien reste, la place n'est pas libérée ;
  constaté pendant le test, fichiers de test supprimés ensuite). Avant la stack : garder la corbeille mais la vider
  automatiquement (tâche planifiée DSM « Vider la corbeille », par ex. fichiers de plus de 30 jours ; emplacement à
  vérifier dans DSM), sinon torrents retirés et fichiers remplacés par Sonarr/Radarr s'y accumulent.
  **Partage limité, automatique** (décision du 2027-01-01 : pas de partage indéfini) : qBittorrent *Options → BitTorrent
  → Limites de partage*, par ex. ratio 1 **ou** 7 jours, action « Supprimer le torrent et ses fichiers » ; Radarr/Sonarr
  *Completed Download Handling → Remove* (limites réglables aussi par indexeur). Grâce au lien physique, seul le nom sous
  `Torrents/` disparaît (le film reste dans `Vidéos`) et la copie en corbeille ne coûte pas de place tant que le fichier
  de la bibliothèque existe. **Jellyfin en essai à côté de Plex**
  (décision du 2026-12-31 : Plex reste en place, Jellyfin lit la même bibliothèque `DS920-Media`, remplacement éventuel
  décidé après l'essai) ; hôtes NPM `.int` + « Deny Internet » ; accès externe éventuel par `home.zenobia.ca` ou Tailscale.
- **Stack Home Assistant** (demandée le 2026-12-31) : image `ghcr.io/home-assistant/home-assistant` (installation
  *Container* : pas d'add-ons, HACS installable à la main), `network_mode: host` (découverte des appareils), volume
  `homeassistant_config`, hôte NPM `.int` avec Websockets (`trusted_proxies` à régler). Intégrations voulues (à vérifier
  au moment de le faire) :
  - **Google Home** : intégration Google Assistant manuelle (projet Google Cloud) **ou** Nabu Casa (payant) ; la version
    manuelle exige que Google joigne HA en HTTPS depuis Internet : rouvrir 443 vers NPM pour un nom `home.zenobia.ca`
    (règle des redirections), ou Nabu Casa sans port ouvert ;
  - **Sinopé** : intégration communautaire Neviweb (HACS) par le nuage Sinopé, ou en local (Zigbee, clé USB à passer à la VM) ;
  - **Hilo** (Hydro-Québec) : intégration communautaire (HACS) ;
  - **Hyundai** : intégration communautaire Kia/Hyundai (Bluelink, région Canada) par HACS.
- **Minecraft** : si besoin, `itzg/minecraft-server` (un conteneur par monde) plutôt que MineOS.
- **Audiobookshelf** : retiré le 2026-12-29 (peu utilisé, hors service depuis le 2026-12-24, cause non diagnostiquée). Pour le
  remonter : `Tools/_archive/audiobookshelf/docker-compose.yml` (image `:edge` du 2026-12-19, bibliothèque sur `DS920-Media`),
  nouveaux volumes vides (anciens supprimés après le 2027-01-19), Proxy Host NPM à recréer ; décider alors de sa sauvegarde.
- **ESXi 7.0 → 8.0** (fin de support depuis oct. 2025).
- **Routeur** : l'USG-Pro-4 est en fin de vie (remplacement éventuel par une passerelle UniFi récente).
- **Traefik à la place de NPM** (révision possible de la décision 7, intérêt de l'utilisateur le 2026-12-31) : règles en
  étiquettes Docker dans chaque compose, certificats par l'API Porkbun, tout dans Git et déployé par le polling Portainer ;
  plus aucun Proxy Host à créer à la main. NPM n'a pas de configuration versionnable (base SQLite, interface ou API).
- **Streams NPM** (TCP/UDP) : essais non fonctionnels, conservés tels quels dans `npm_data` (`7901` →
  `satisfactory-mario-01:7921`, nom de conteneur irrésoluble depuis un autre hôte ; `8085` → `192.168.0.169:8085`).
  Le compose ne publie pas leurs ports : sans effet. À revoir (port à publier, conflit avec les ports des jeux) ou
  supprimer.

## Sauvegardes (point sensible)

- **Satisfactory** : `scripts/backup-satisfactory.sh` (dans le dépôt depuis le 2026-12-28, installé dans `/usr/local/bin`), cron `0 2 * * *` (heure de Toronto, `CRON_TZ`), miroir `rsync -a --delete` de
  `/var/lib/docker/volumes/satisfactory-*/_data/saved` vers `/mnt/backups_docker/satisfactory/<serveur>`. Défaut : le
  `--delete` propage aussi une suppression ou une corruption. Gardé tel quel (décision du 2026-12-23).
- **Outils** (décision du 2026-12-23) : `scripts/backup-volumes.sh` (installé dans `/usr/local/bin`, cron `30 2 * * *` (heure de Toronto),
  journal `/var/log/backup-volumes.log`) : un `.tgz` par volume et par jour dans `/mnt/backups_docker/docker/<date>/`,
  rétention 30 jours, archive faite dans un conteneur `alpine` (propriétaires conservés ; l'hôte n'a pas tar).
  Volumes : `pihole_etc`, `qbittorrent_config`, `gluetun_data`, `npm_data`, `npm_letsencrypt`, `portainer_data`,
  `unifi_backup`. `backup-snapshots.sh` (liens physiques, jamais testé)
  retiré : le CIFS (`forceuid`, `nounix`) perd les propriétaires et ne garantit pas les liens physiques. Détails :
  MIGRATION.md §9. **Vérifié le 2026-12-24** : premier lancement sans erreur (7 archives, 61 Mo), cron en place, restauration de `npm_data` dans un volume de test identique à l’original (noms, droits, propriétaires, tailles, dates des fichiers ; seules les dates des dossiers diffèrent, tar de busybox).
- **UniFi** : sauvegardes `.unf` automatiques dans `unifi_backup` (réglage *Settings → System → Backups* activé, confirmé le 2026-12-24 ;
  premier fichier `autobackup_9.5.21_20261224_0530_….unf`, 60 Ko, dans `autobackup/`) ; jamais de copie brute de `unifi_db`.
- `/mnt/backups_docker` = partage NAS `//192.168.0.60/backups_docker` (renommé de `backups_satisfactory` le 2026-12-28, ancien point de montage `/mnt/backups_satisfactory` ; fstab, cifs,
  `credentials=/etc/.smbcredentials`, `nofail`). **Corrigé le 2026-12-21** : le montage échouait depuis le 2026-09-22 parce
  que `cifs-utils` (`mount.cifs`) n'était plus installé (sans lui, `credentials=` est ignoré : « bad option », puis
  `STATUS_LOGON_FAILURE`) ; à cause de `nofail`, le cron écrivait en silence sur le disque de la VM. `cifs-utils` réinstallé,
  partage monté, garde-fou ajouté dans `/usr/local/bin/backup-satisfactory.sh` (`mountpoint -q` : échec si le NAS n'est pas
  monté, horodatage `=== <date>` dans `/var/log/backup-satisfactory.log` ; ancien script en `.bak-2026-12-21`). Sauvegarde
  lancée à la main : les 10 serveurs identiques volume/NAS. Les volumes sont la référence (décision de l'utilisateur) : copies
  locales `/mnt/backups-satisfactory` (ancienne copie manuelle) et `/mnt/backups_satisfactory.local-2026-12` supprimées le 2026-12-21.
  Les serveurs `robtme` (Mario) ont bien un dossier `saved/server`.
- **Copie hors site** (Hyper Backup du DS920, tâche `Backup_ChezMaman`) : vers le Synology de la mère de l’utilisateur
  (`muspelm.diskstation.me`, à quelques km), chaque jour à **3 h** (heure locale, après les scripts de 2 h et 2 h 30 ; était à 3 h 30 jusqu’au 2026-12-29) ;
  dossiers `Backups_Docker`, `Documents`, `Media` en partie (D&D, Livres, Musique, Souvenirs) ; `sources` exclu (téléchargements
  qBittorrent) : n’y rien mettre à garder. Contrôle d’intégrité actif (dernier : 2026-12-27). En sens inverse, ce NAS distant
  sauvegarde vers le DS920 (port 6281). **Validé le 2026-12-29** : rotation 256 versions quotidiennes (≈ 8,5 mois, plus anciennes
  d’abord) ; **non chiffrée** (gardé ainsi : NAS distant contrôlé par l’utilisateur ; le chiffrement exigerait une nouvelle tâche) ;
  restauration de `docker/2026-12-24/npm_data.tgz` par l’explorateur de versions (*Copier vers*) : md5 identique, `gzip -t` OK.
- **Heures** : diaspola est en **UTC** ; le crontab commence par `CRON_TZ=America/Toronto` (2026-12-29) pour que 2 h / 2 h 30
  restent avant Hyper Backup, été comme hiver. Avant, `0 3` / `30 3` tournaient en fait à 22 h / 22 h 30 (heure de l’Est).
- Compléments à prévoir : sauvegarde des VMs dans ESXi, Portainer (*Settings → Backup*, fait le 2026-12-23) après chaque changement important.
- Reconstruction à zéro : les volumes `external` doivent exister avant le déploiement. Les volumes CIFS `DS920-*`
  (identifiants hors Git) et le réseau macvlan sont à recréer à la main.

## Garde-fous (ne pas faire)

- Pas de `docker volume prune`, pas de suppression de volume ou de dossier `/data/compose/*` avant 2 à 3 semaines
  de fonctionnement stable. Un volume « dangling » peut contenir le monde d'un serveur arrêté.
- Ne jamais cocher la suppression des volumes en retirant une stack dans Portainer.
- Pas de secrets, clés API ni mots de passe dans Git ni dans les logs collés. Ne pas lire le contenu des
  `secrets.env` locaux (noms de variables seulement).
- Pas de `tdnf update -y` à l'aveugle ; pas de redémarrage sans snapshot ESXi et sans avoir vérifié `/boot/photon.cfg`.
- Ne pas mettre à jour Mongo 3.6 ; UniFi plafonné à 10.6 par Renovate (USG-Pro-4) : v10 = projet à part, lié au remplacement du routeur.
- Ne pas déplacer/renommer un compose déployé, ni supprimer une branche suivie par Portainer, sans repointer la stack.
- Syntaxe des 15 compose validée le 2026-12-19 (MIGRATION.md §11 G2) ; à refaire après chaque modification.
  L'existence des volumes `external` n'est pas vérifiée par cette commande.

## Arborescence

```
Games/
  Satisfactory/Servers-{Mario,JC,Enfants}/   servers-docker-compose.yml
  Satisfactory/Servers-Chef/      server01-docker-compose.yml
  _archive/                       Barotrauma-Phil, Minecraft-Ben, Subnautica-Phil, ProjectZomboid, MineOS (retirées, ne pas déployer)
Tools/
  nginx-proxy-manager/  pihole/  porkbun-ddns/  qbittorrent-vpn/  unifi/
  _archive/                       arch-qbittorrentvpn (remplacé par qBittorrent + Gluetun), audiobookshelf (retiré le 2026-12-29)
Infra/portainer/                  (CLI, pas via Portainer)
scripts/                          sauvegardes, migration, aide ; installés sur diaspola par curl dans /usr/local/bin (pas de git sur l’hôte)
MIGRATION.md  README.md  renovate.json
```

Ports Satisfactory : Mario 7901-7909, JC 7911-7919, Chef 7921-7929, Enfants 7931-7939
(port de messagerie = port de jeu + 1000).
