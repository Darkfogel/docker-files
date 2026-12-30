# Plan de migration des données

Cible : tout sur **diaspola**. Les VMs shangrila (NPM) et pogrom (UniFi, Portainer) sont vidées puis éteintes.
Les commandes se lancent en root sur la VM indiquée. Les scripts sont dans `scripts/`.

## 0. Principes (à lire avant de toucher à quoi que ce soit)

1. **La plupart des données ne bougent pas.** Les volumes nommés existants (Satisfactory, Zomboid, Minecraft,
   Subnautica, Audiobookshelf, MineOS…) sont déclarés `external: true` sous leur nom exact : la nouvelle stack se
   rattache simplement aux données actuelles.
2. **Piège n°1 : les dossiers relatifs.** Pi-hole, qBittorrent, NPM et UniFi (sauvegardes) écrivent dans
   `/data/compose/<ID>/...` *sur le disque de la VM*. Quand une stack est supprimée puis recréée dans Portainer,
   son ID change : le nouveau dossier est vide et la configuration paraît perdue (elle reste dans l'ancien
   dossier). Ces données sont donc **copiées dans des volumes nommés avant** de recréer la stack.
3. **Piège n°2 : un volume non déclaré `external`.** Compose en créerait un vide, préfixé du nom de la stack.
4. **Aucune suppression.** Ni `docker volume prune`, ni suppression de volumes en retirant une stack, ni
   suppression d'ancien dossier/VM avant 2 à 3 semaines de fonctionnement stable.
5. **Un seul changement à la fois**, avec un retour arrière possible (§10).

## 1. Inventaire

| Stack | Où sont les données aujourd'hui | Action |
|---|---|---|
| Satisfactory ×11, Zomboid, Subnautica ×2, MineOS, Minecraft Ben, Audiobookshelf (config/metadata) | volumes nommés (diaspola) | **aucune copie** : redéployer (§3) |
| Médias (`DS920-Media`, `DS920-Sources`) | partages CIFS du NAS | aucune : volumes `external` |
| Pi-hole | dossier `/data/compose/60/Tools/pihole/etc-pihole` (diaspola) | **fait le 2026-12-22** : copié vers `pihole_etc` (§4) |
| qBittorrent | dossier `/data/compose/87/config` (diaspola) | copier vers `qbittorrent_config` (§4) |
| Nginx Proxy Manager | dossiers `data` et `letsencrypt` sous `/data/compose/68/Tools/nginx-proxy-manager` (**shangrila**) | **fait le 2026-12-22** : copiés dans `npm_data` / `npm_letsencrypt` (§5) |
| UniFi | volumes `unifi_controller_stack_*` + dossier `/data/compose/11/backup` (**pogrom**) | **fait le 2026-12-22** : sauvegarde `.unf` restaurée dans les volumes `unifi_*` (§6) |
| Portainer | volume `portainer_data` (diaspola) | aucune (§7) |
| Orphelins | voir §8 | trier, archiver, puis supprimer |

## 2. Phase 0 — Préparation (une fois)

1. **Snapshot ESXi** des trois VMs.
2. Compléter les `# TODO` des compose, pousser, puis préparer la bascule Git (§11, étapes G0 à G2).
3. Mettre les scripts sur diaspola (`git clone` dans `/opt/docker-files`, ou `scp -r scripts root@diaspola:/opt/docker-files/`)
   puis `chmod +x /opt/docker-files/scripts/*.sh`.
4. Créer le réseau partagé : `/opt/docker-files/scripts/00-create-networks.sh`
5. **Sauvegarder** tous les volumes de diaspola (§9, première exécution à la main) et télécharger la sauvegarde
   de Portainer (*Settings → Backup Portainer*).
6. Relever ce que l'audit ne montrait pas :
   ```bash
   scripts/running-digests.sh                   # images exactes, pour épingler
   scripts/dump-env.sh satisfactory-mario-01    # à répéter pour chaque conteneur
   docker inspect Mineos-01 --format '{{.NetworkSettings.Networks.minecraft_default.IPAddress}}'
   ```
7. Vérifier que les dossiers « relatifs » existent bien sur l'hôte (sinon, ne pas continuer, me le dire) :
   ```bash
   # diaspola
   ls -la /data/compose/60/Tools/pihole/etc-pihole /data/compose/87/config
   # shangrila
   ls -la /data/compose/68/Tools/nginx-proxy-manager/
   # pogrom
   ls -la /data/compose/11/backup
   ```
8. Avant de déployer, vérifier que les compose se lisent : la commande du §11 G2
   (le plugin `docker compose` n'est pas installé sur Photon OS : elle passe par l'image `docker:cli`).

## 3. Phase 1 — Stacks sans migration de données (diaspola)

Ordre conseillé (du moins critique au plus critique) : `porkbun-ddns` (après avoir compris sa boucle de
redémarrage), `audiobookshelf-01`, puis les quatre
stacks Satisfactory (une à la fois, hors des heures de jeu).

Pour chaque stack :

1. Sauvegarder ses volumes : `scripts/volume-tar.sh export <volume> /chemin/<volume>.tgz`
   (ou le script de sauvegarde complet du §9).
2. Dans Portainer, ouvrir la stack actuelle et **copier son contenu (éditeur + variables)** dans un bloc-notes.
   Reporter dans le `docker-compose.yml` du dépôt le bloc `environment:` (secrets en `${VARIABLE}`), puis pousser.
3. Déployer la version du dépôt :
   - **Stack déjà déployée depuis Git** (Satisfactory Chef, Enfants, JC, audiobookshelf-01,
     porkbun-ddns) : **bascule sur place** vers `main` (§11, étape G3). Pas de suppression de stack.
   - **Autres stacks** (mineos… ; satisfactory-mario faite le 2026-12-21) : *Stop* puis *Remove* la stack ou le conteneur actuel. **Ne cocher aucune
     suppression de volumes** (si l'option apparaît), puis vérifier : `docker volume ls | grep <nom>` doit toujours
     lister les volumes. Créer ensuite la stack depuis le dépôt (voir README), avec le **même nom**, référence
     `refs/heads/main`.
4. Vérifier :
   ```bash
   docker ps --filter name=<conteneur> --format 'table {{.Names}}\t{{.Status}}'
   docker inspect <conteneur> --format '{{range .Mounts}}{{.Name}} {{end}}'   # mêmes volumes qu'avant
   docker logs <conteneur> --tail 30
   ```
   Pour un serveur de jeu : se connecter et vérifier que la sauvegarde/le monde est bien celui d'avant.

Cas particuliers :
- **Zomboid** : retiré le 2026-12-20 (pas de bascule) : voir §8 pour l'archive et le retrait.
- **minecraft-ben-01 et subnautica-phil** : retirées le 2026-12-19 (pas de bascule) : voir §8 pour l'archive et le retrait.
- **MineOS** : retiré le 2026-12-21 (pas de bascule) : voir §8 pour l'archive et le retrait.
- **Satisfactory Chef, Enfants, JC** : basculées sur `main` (Chef et Enfants le 2026-12-20, JC le 2026-12-21).
  `satisfactory-1.2` a été recréé depuis son propre service, sur le même volume, avec `STEAMBETA=true`.
- **audiobookshelf-01** : vérifier les noms réels des volumes (`docker volume ls | grep audiobooks`).
- **porkbun-ddns** : saisir `APIKEY` et `SECRETAPIKEY` dans les variables de la stack AVANT la bascule.

## 4. Phase 2 — Dossiers relatifs → volumes nommés (diaspola)

**Pi-hole** (coupure DNS de quelques minutes : si Pi-hole est ton DNS, le faire hors des heures d'usage et
prévoir un DNS secondaire sur le routeur) :
```bash
docker stop pihole
/opt/docker-files/scripts/migrate-bind-to-volume.sh /data/compose/60/Tools/pihole/etc-pihole pihole_etc
# comparer les deux tailles affichées, puis basculer la stack pihole sur main (§11, G3)
```
**qBittorrent** :
```bash
docker stop arch-qbittorrent gluetun
docker volume create qbittorrent_config && docker run --rm -v /data/compose/87/config:/from:ro -v qbittorrent_config:/to alpine sh -c 'cp -a /from/. /to/ && du -sh /from /to'
# Stacks → arch-qbittorrent → Remove (sans volumes), puis recréer depuis Git avec les 6 secrets (KeePass)
```
Liste de serveurs de gluetun (volume `gluetun_data`, à créer et remplir **avant** le déploiement ; celle de l'image
était périmée : échec à Montréal, redirection de port en échec à Toronto) :
```bash
docker volume create gluetun_data && docker run --rm -v gluetun_data:/gluetun qmcgaw/gluetun@sha256:588669f087afa1c57199bd82dcb9160a141cf1285a3eb8a0baa0d513feca98fa update -providers "private internet access" -minratio 0.5
```
(`-minratio 0.5` : le seuil par défaut, 0.8 des serveurs connus, fait échouer la mise à jour quand PIA a retiré
des serveurs : 406 puis 395 trouvés pour 512 connus le 2026-12-21. Plus la valeur est basse, plus la mise à jour est tolérante.)
Le compose de `main` publie l'interface web sur **8081** (décision 6) et corrige l'ancienne stack : région VPN
sur gluetun (elle était sur qBittorrent, le VPN sortait par Sydney), JSON d'authentification du serveur de contrôle
sans apostrophes (qBittorrent ne recevait pas le port redirigé), `FIREWALL_OUTBOUND_SUBNETS` erroné retiré,
`./etc/localtime` remplacé par `TZ`.
Les anciens dossiers `/data/compose/60` et `/data/compose/87` restent en place : ne pas les supprimer avant
plusieurs semaines. Après le redéploiement, le réseau `nginx-proxy-manager_default` n'est plus utilisé par Pi-hole ;
le supprimer plus tard avec `docker network rm` seulement s'il n'a plus aucun conteneur.

## 5. Phase 3 — Nginx Proxy Manager (shangrila → diaspola)

**Fait le 2026-12-22** (étapes 1 à 6). Après coup : Proxy Hosts `pihole` et `unifi` repointés sur les noms de
conteneurs (réseau `proxy`, voir CLAUDE.md Leçons) ; Pi-hole : `address=/home.zetegenia.ca/192.168.0.65` à la place
des enregistrements locaux vers .66 ; USG : `server=/home.zetegenia.ca/192.168.0.65`.

Relevé du 2026-12-22 : NPM 2.13.5 (`jc21/nginx-proxy-manager@sha256:cd9eba29…`, épinglé dans le compose), SQLite,
aucune variable ; données en montages relatifs `/data/compose/68/Tools/nginx-proxy-manager/{data,letsencrypt}`
(6,9 Mo + 196 Ko). Proxy Hosts vers des IP (aucun nom de conteneur), certificat générique `*.home.zetegenia.ca`
par DNS Porkbun (identifiants copiés avec les données, le port 80 n'est pas nécessaire au renouvellement).
Ni tar ni scp utiles sur les hôtes : la copie passe par des conteneurs `alpine` et un tuyau ssh.

1. Sur diaspola : `docker volume create npm_data && docker volume create npm_letsencrypt`
2. Portainer, environnement shangrila : *Stop* de la stack `nginx-proxy-manager` (copie cohérente de SQLite ;
   l'accès depuis Internet est coupé à partir d'ici).
3. Sur shangrila (demande le mot de passe root de diaspola) :
   `docker run --rm -v /data/compose/68/Tools/nginx-proxy-manager:/src:ro alpine tar czf - -C /src data letsencrypt | ssh root@192.168.0.65 "docker run --rm -i -v npm_data:/x/data -v npm_letsencrypt:/x/letsencrypt alpine sh -c 'tar xzf - -C /x && du -s /x/data /x/letsencrypt'"`
4. Portainer, environnement diaspola : *Add stack* `nginx-proxy-manager`, Repository, `refs/heads/main`,
   `Tools/nginx-proxy-manager/docker-compose.yml`, aucune variable.
5. Tester : interface `http://192.168.0.65:81` (même compte), puis un hôte sans passer par le routeur :
   `curl.exe -skI --resolve audiobookshelf.home.zetegenia.ca:443:192.168.0.65 https://audiobookshelf.home.zetegenia.ca`
6. Bascule : dans UniFi (*Settings → Routing/Firewall → Port Forwarding*), ports 80 et 443 vers `192.168.0.65`.
   Corriger le Proxy Host `ngnix.home.zetegenia.ca` (→ `192.168.0.65:81`).
7. Retour arrière : redirections vers `192.168.0.66`, *Start* de la stack sur shangrila (données intactes).
8. Laisser shangrila intacte 2 à 3 semaines.

## 6. Phase 4 — UniFi (pogrom → diaspola)

**Fait le 2026-12-22** (étapes 1 à 7). Reste : étape 9 (échéance dans CLAUDE.md).

Prérequis faits le 2026-12-21 : contrôleur 9.5.21 (images de pogrom épinglées par digest dans le compose), port 8080
libre sur diaspola (qBittorrent sur 8081), réseau `proxy` présent, **Inform Host = `unifi.int.zenobia.ca`**
(enregistrement local Pi-hole, transmis par l'USG via `config.gateway.json`).

1. Sur diaspola, créer les volumes :
   `for v in db dbcfg dir data log cert init run backup; do docker volume create unifi_$v; done`
2. Déployer la stack `unifi` depuis Git (`Tools/unifi/docker-compose.yml`, `refs/heads/main`), variable `TZ`.
   Attendre `healthy` (jusqu'à 5 min), puis ouvrir `https://192.168.0.65:8443`.
3. Sur pogrom (*Settings → System → Backup*) : **télécharger une sauvegarde `.unf` fraîche** (réglages seulement
   suffit), juste avant la bascule : tout changement fait ensuite sur pogrom serait perdu.
4. Sur diaspola, à l'assistant de premier démarrage : **restaurer** cette sauvegarde (pas de nouveau site).
   Puis **vérifier l'Inform Host Override** (`unifi.int.zenobia.ca`) et les identifiants *Device SSH Authentication* :
   le `.unf` ramène ces réglages, et `config.gateway.json`, tels qu'au moment de la sauvegarde.
5. Remplacer `config.gateway.json` par la version du dépôt :
   `docker run --rm -v unifi_data:/d alpine sh -c 'mkdir -p /d/sites/default && wget -qO /d/sites/default/config.gateway.json https://raw.githubusercontent.com/Darkfogel/docker-files/main/Tools/unifi/config.gateway.json && chown -R 999:999 /d/sites && ls -l /d/sites/default'`
6. Bascule : dans Pi-hole, `unifi.int.zenobia.ca` → `192.168.0.65` (si l'USG répond encore vide ou .64 :
   `clear dns forwarding cache` en SSH sur l'USG). Les équipements rejoignent diaspola au prochain inform (vérifier sur l'USG : `mca-cli-op info`, et « Online » dans la nouvelle interface).
7. Arrêter (*Stop*, **pas** supprimer) la stack `unifi_controller_stack` dans Portainer sur pogrom.
8. Retour arrière : Pi-hole → `192.168.0.64`, redémarrer la stack de pogrom. Secours par équipement :
   SSH, `set-inform http://192.168.0.65:8080/inform` (ou `.64`).
9. Garder pogrom intacte 2 à 3 semaines.

## 7. Phase 5 — Un seul Portainer

État relevé le 2026-12-23 : le serveur de diaspola (2.45.5, `docker run`, volume `portainer_data`) gère déjà
diaspola (local), shangrila et pogrom (agents 2.33.2, port 9001) ; les fichiers des stacks de ces agents sont dans
son `/data/compose/` (11, 68…). Le Portainer de **pogrom** (conteneur `Portainer`, image de 2025-09, port 9000,
volume `portainer_data` de pogrom, dossier `compose/` vide) est un ancien serveur sans stack.

1. Sauvegarde du serveur de diaspola : *Settings → Backup Portainer*, avec mot de passe (KeePass), fichier copié
   hors de la VM (NAS).
2. Vérifier dans le Portainer de diaspola que les trois environnements sont « Up ».
3. Arrêter l'ancien serveur de pogrom, sans le supprimer :
   `docker update --restart=no Portainer && docker stop Portainer` (retour arrière : `docker start Portainer`).
   Conteneur et volume disparaissent avec pogrom (ou à sa remise à neuf).
4. Le conteneur de diaspola reste en `docker run` (pas de plugin Compose) : `Infra/portainer/docker-compose.yml`
   sert de référence (image épinglée, suivie par Renovate) et contient la commande et la procédure de mise à jour.
5. Les agents restent jusqu'à l'extinction de shangrila et la décision sur pogrom (ils servent aux échéances du
   2027-01-12). Ne pas les mettre à jour séparément.

## 8. Volumes orphelins (à trier, pas à supprimer à l'aveugle)

| Volume(s) | VM | Piste |
|---|---|---|
| `azerothcore-wotlk-01_ac-client-data`, `_ac-database` | diaspola | reste d'un serveur supprimé : archiver puis supprimer, ou garder |
| `archqbittorrent-vpn`, `archqbittorrent-vpn-02` | diaspola | non montés par un conteneur actif |
| `satisfactory-mario-05` | diaspola | test SatisfactoryPlus retiré du compose Mario le 2026-12-19 : exporter puis supprimer |
| `minecraft-Ben-01`, `minecraft-ben-01`, `minecraft-01` | diaspola | Minecraft Ben retiré le 2026-12-19 (+ deux anciens conteneurs arrêtés) : exporter les trois, puis supprimer |
| `subnautica-phil-config-01`, `subnautica-phil-gamefiles-01` | diaspola | Subnautica Phil retiré le 2026-12-19 : exporter (config = monde ; gamefiles = installation du jeu copiée), puis supprimer |
| `zomboid-01`, `zomboid_gamefiles` | diaspola | Zomboid retiré le 2026-12-20 : exporter `zomboid-01` sans `Logs/` (14 Go de logs de la boucle ; le reste ≈ 215 Mo) ; gamefiles = installation du jeu, non archivée ; supprimer au plus tôt le 2027-01-10 |
| `mineos-01` + réseau macvlan `minecraft_default` | diaspola | MineOS retiré le 2026-12-21 : archive `mineos-01-2026-12-21.tgz` ; supprimer volume et réseau au plus tôt le 2027-01-11 |
| `barotrauma-phil-01` | diaspola | serveur arrêté depuis 14 mois : exporter |
| 12 volumes à nom de hash (6 à l'audit du 2026-12-17) | diaspola | `docker volume ls -f dangling=true` ; dater avec `docker volume inspect -f '{{.CreatedAt}} {{.Name}}'` |
| `unifi-controller_*` (8) et 3 hashs | pogrom | ancien déploiement : la stack active utilise `unifi_controller_stack_*` |

Taille d'un volume avant de décider, puis archive de sécurité :
```bash
docker run --rm -v <volume>:/v:ro alpine du -sh /v
scripts/volume-tar.sh export <volume> /mnt/backups_docker/docker/archives/<volume>-AAAA-MM-JJ.tgz
```
Sans le dépôt sur l'hôte (pas de git, pas de `tar` sur Photon OS), tout se fait dans un conteneur `alpine` :
```bash
A=/mnt/backups_docker/docker/archives; mkdir -p $A
docker run --rm -v <volume>:/v:ro -v $A:/o alpine tar czf /o/<nom>-AAAA-MM-JJ.tgz -C /v .
# vérifier (intégrité + nombre de fichiers)
docker run --rm -v $A:/o:ro alpine sh -c 'for f in /o/*.tgz; do gzip -t "$f" && echo "OK $f : $(tar tzf "$f" | wc -l) fichiers" || echo "ERREUR $f"; done'
```
**Piège** : le partage SMB du NAS ignore la casse. Deux volumes qui ne diffèrent que par une majuscule
(`minecraft-Ben-01` / `minecraft-ben-01`) doivent recevoir des noms d'archive distincts, sinon le second écrase le premier.
Supprimer (`docker volume rm <volume>`) seulement après avoir vérifié l'archive et attendu quelques semaines.

## 9. Sauvegardes récurrentes

### Ce qui est sauvegardé (décision du 2026-12-23)
| Quoi | Comment | Où |
|---|---|---|
| Satisfactory (dossier `saved` de chaque volume) | `scripts/backup-satisfactory.sh` (installé dans `/usr/local/bin`), vers `satisfactory/<serveur>` du partage, cron `0 2 * * *` (Toronto), miroir `rsync -a --delete` (garde-fou `mountpoint` depuis le 2026-12-21) | `/mnt/backups_docker/<serveur>` |
| Outils : `pihole_etc`, `qbittorrent_config`, `gluetun_data`, `npm_data`, `npm_letsencrypt`, `portainer_data`, `unifi_backup` | `scripts/backup-volumes.sh`, cron `30 2 * * *` (Toronto) : un `.tgz` par volume et par jour, rétention 30 jours | `/mnt/backups_docker/docker/<AAAA-MM-JJ>/` |

Non sauvegardés : Audiobookshelf (ne fonctionne pas pour l’instant, 2026-12-24 : sauvegarde à décider quand il sera réparé ; bibliothèque sur le NAS), `unifi_db` (copie à chaud
de MongoDB incohérente : le `.unf` suffit), volumes de jeu hors Satisfactory (futurs serveurs : à décider à leur arrivée).
Défaut connu du miroir Satisfactory : une suppression ou une corruption sur le serveur est recopiée la nuit suivante.

### Pourquoi des archives `.tgz` (et plus `backup-snapshots.sh`)
Le NAS est monté en CIFS (`forceuid`, `nounix`) : des fichiers copiés y perdent leur propriétaire (UniFi et Mongo = 999,
etc.) et les liens physiques de `rsync --link-dest` n'étaient pas garantis. Une archive conserve propriétaires et droits,
et se restaure d'une commande. Volumes petits (≈ 240 Mo au total) : ≈ 20 Go pour 30 jours, sur 1,5 To libres.
L'hôte n'a ni git ni tar : le script est téléchargé dans `/usr/local/bin` et archive dans un conteneur `alpine`.
Garde-fous : échec si le NAS n'est pas monté, archive vérifiée (`gzip -t`) puis renommée, code retour non nul et pas
de `last-success` si un volume manque ; journal `/var/log/backup-volumes.log`.

### Mise en place sur diaspola
```bash
curl -fsSL -o /usr/local/bin/backup-volumes.sh https://raw.githubusercontent.com/Darkfogel/docker-files/main/scripts/backup-volumes.sh
chmod +x /usr/local/bin/backup-volumes.sh
/usr/local/bin/backup-volumes.sh            # premier lancement à la main : lire chaque ligne
(crontab -l; echo '30 2 * * * /usr/local/bin/backup-volumes.sh >> /var/log/backup-volumes.log 2>&1') | crontab -   # précédé de CRON_TZ=America/Toronto
```

### Restauration (à tester une fois, puis après chaque changement du script)
Conteneur arrêté, puis :
```bash
docker run --rm -v <volume>:/v -v /mnt/backups_docker/docker/<AAAA-MM-JJ>:/b:ro alpine sh -c 'tar xzf /b/<volume>.tgz -C /v'
```
Test sans risque : restaurer dans un volume neuf (`docker volume create test-restore`) et comparer
(`ls -lan`, propriétaires compris) avec l'original. Une sauvegarde jamais restaurée n'est pas une sauvegarde.

### Ce que ça ne couvre pas
- **Copie hors du NAS** (règle 3-2-1) : le NAS porte à la fois les partages et les sauvegardes. Piste : `restic` ou
  Hyper Backup du Synology vers un disque externe ou le cloud.
- **Les VMs elles-mêmes** : sauvegarde ESXi (ghettoVCB, Veeam Community Edition…), complémentaire.
- **Exports intégrés**, à garder en plus des archives à chaud : UniFi `.unf` automatique (*Settings → System →
  Backups*, quotidien), Portainer (*Settings → Backup*, avec mot de passe KeePass, après chaque changement important),
  Pi-hole (*Settings → Teleporter*).

### Export complet à la demande
`scripts/volume-tar.sh export <volume> <fichier.tgz>` : archive ponctuelle d'un volume (avant une migration ou un
gros changement, ou avant suppression, §8).

## 10. Retour arrière

- **Stack Git défaillante** : *Remove*, puis recréer l'ancienne stack à partir du contenu copié au §3.2
  (les volumes d'origine sont intacts).
- **Pi-hole / qBittorrent** : l'ancien dossier `/data/compose/<ID>/...` n'a pas été modifié : on peut repointer
  temporairement l'ancienne stack dessus.
- **NPM / UniFi** : rallumer shangrila / pogrom, remettre les redirections du routeur.
- **En dernier recours** : restaurer le snapshot ESXi de la VM.

## 11. Bascule Git : de `feature/infra-traefik-ddns` vers `main`

Inventaire du 2026-12-19 (vérifié dans Portainer) : Satisfactory Chef, Enfants et JC suivent `satisfactory-poc` ;
subnautica-phil, audiobookshelf-01, pihole, porkbun-ddns et minecraft-ben-01 suivent `feature/infra-traefik-ddns`.
Pour chacune, le commit déployé a le même contenu que la tête de sa branche. La référence se change dans
*Edit stack settings*, puis *Pull and redeploy*. État de GitOps (mise à jour auto) : non relevé.
**Mise à jour du 2026-12-21** : Chef, Enfants et JC suivent maintenant `main` ; seule pihole suit encore
`feature/infra-traefik-ddns` (audiobookshelf-01 et porkbun-ddns basculées, subnautica-phil et minecraft-ben-01 retirées).
**Mise à jour du 2026-12-22** : pihole suit `main` ; `feature/infra-traefik-ddns` supprimée (tag `pre-migration-2026-12`). Bascule terminée.
Cible : **toutes les stacks suivent `refs/heads/main`**, et des **tags** servent de points de retour.

### Pourquoi `main` plutôt qu'un tag comme référence

| | Référence = `main` | Référence = tag (`v1.2`…) |
|---|---|---|
| Mise à jour | un merge, puis *Pull and redeploy* (ou automatique) | modifier la référence de **chaque** stack (≈15) à chaque version |
| GitOps (mise à jour auto) | possible | inutile : un tag ne bouge pas |
| Retour arrière | pointer la stack sur un tag, le temps de corriger | pointer sur le tag précédent |

Choix : **`main` pour toutes les stacks**, protégée (modifications par pull request seulement), et un **tag par
vague validée** (`deploy-AAAA-MM-JJ`). Un serveur de jeu ne change donc que si tu cliques *Pull and redeploy* ;
les tags servent à revenir en arrière, pas à déployer au quotidien.

GitOps (*Automatic updates*) : activé seulement pour `porkbun-ddns` et `audiobookshelf-01`. Désactivé pour les jeux
(un redéploiement coupe les joueurs), Pi-hole (coupure DNS), NPM et UniFi (accès réseau).

### Étapes

**G0. Inventaire (Portainer, lecture seule).** Pour chaque stack, relever dans un tableau : déployée depuis Git
ou non, *Repository reference*, *Compose path*, GitOps actif ou non, variables d'environnement. Corriger le
tableau du §11 « État par stack » ci-dessous si la réalité diffère.

**G1. Geler les anciennes branches.** Ne plus commiter sur `satisfactory-poc` ni `feature/infra-traefik-ddns` (état déployé).
Poser un tag sur cet état, pour pouvoir y revenir même après suppression de la branche :
```bash
git tag -a pre-migration-2026-12 ac4a596 -m "État déployé avant la bascule vers main"
git push origin pre-migration-2026-12
```

**G2. Préparer `main`.** Fusionner la branche de préparation dans `main` par pull request, après avoir validé chaque
compose sur diaspola :
Une seule commande sur diaspola, sans git (le dépôt est public ; le plugin Compose n'est pas installé sur Photon OS,
la validation tourne dans l'image `docker:cli`). Remplacer `<branche>` (ex. `main`) :
```bash
docker run --rm -e APIKEY=x -e SECRETAPIKEY=x -e OPENVPN_USER=x -e OPENVPN_PASSWORD=x -e GLUETUN_CONTROL_USER=x -e GLUETUN_CONTROL_PASSWORD=x -e QBITTORRENT_WEBUI_USER=x -e QBITTORRENT_WEBUI_PASSWORD=x docker:cli sh -c 'wget -qO- https://codeload.github.com/Darkfogel/docker-files/tar.gz/refs/heads/<branche> | tar xz -C /tmp && cd /tmp/docker-files-* && for f in $(find . -name "*docker-compose*.yml" ! -path "*/_archive/*" | sort); do docker compose -f "$f" config -q && echo "OK $f" || echo "ERREUR $f"; done'
```
Valeurs factices pour les variables obligatoires : seule la syntaxe est testée, pas l'existence des volumes
`external`. Validé le 2026-12-19 sur `chore/centralisation-homelab` : 15 fichiers OK.

**G3. Basculer une stack Git sur place** (une à la fois, dans l'ordre du §3, serveurs de jeu hors des heures de jeu) :
1. Prérequis de la stack remplis (volumes `external` existants, variables saisies : voir « Cas particuliers » du §3).
2. Portainer → *Stacks* → la stack → section Git : *Repository reference* = `refs/heads/main` (au lieu de
   `refs/heads/satisfactory-poc` ou `refs/heads/feature/infra-traefik-ddns`).
   **Laisser *Re-pull image* décoché** pour les jeux : sinon `:latest` peut changer la version du serveur en même
   temps que la bascule (deux changements à la fois).
3. *Pull and redeploy*. Le compose de `main` remplace l'ancien : les conteneurs sont recréés avec les mêmes volumes.
4. Vérifier comme au §3, étape 4. En cas d'échec : remettre la référence sur `refs/tags/pre-migration-2026-12`,
   *Pull and redeploy*.

Les libellés exacts dépendent de la version de Portainer (2.45) ; si le chemin du compose ou la référence ne sont
pas modifiables sur place, recréer la stack (§3, cas « Autres stacks »).

**G4. Stacks hors Git** (créées dans l'éditeur web ou à la main) : les créer depuis le dépôt pendant leur phase
(§3 à §7), directement sur `refs/heads/main`.

**G5. Tag de vague.** Après chaque groupe de stacks validé (par exemple fin de la phase 1) :
```bash
git tag -a deploy-$(date +%F) -m "Phase 1 validée" && git push origin --tags
```

**G6. Nettoyage (2 à 3 semaines après la dernière bascule).** Vérifier qu'aucune stack ne référence encore
l'ancienne branche (Portainer → chaque stack Git), puis supprimer `feature/infra-traefik-ddns` sur `origin`
(`satisfactory-poc` : supprimée le 2026-12-21 après confirmation dans Portainer, historique gardé par le tag
`archive/satisfactory-poc`). Le tag `pre-migration-2026-12` garde l'historique (y compris l'essai Traefik, à
reprendre dans un autre projet : `git show pre-migration-2026-12:Tools/Traefik/docker-compose.yml`).

**Ensuite (routine).** Branche → pull request → merge dans `main` → *Pull and redeploy* (jeux, infra) ou
automatique (porkbun, audiobookshelf) → tag si la vague est importante. Les PR Renovate suivent le même chemin.

### État par stack (à corriger à l'étape G0)

| Stack | Fichier dans `main` | Déployée depuis Git ? | Bascule |
|---|---|---|---|
| satisfactory-mario | `Games/Satisfactory/Servers-Mario/servers-docker-compose.yml` | oui (depuis le 2026-12-21, `/data/compose/88`) | **recréée depuis Git le 2026-12-21** (même nom, mêmes volumes ; mario-05 non recréé) |
| satisfactory-chef-01 | `Games/Satisfactory/Servers-Chef/server01-docker-compose.yml` | oui | **basculée sur `main` le 2026-12-20** (avec `satisfactory-1.2`, même volume) |
| satisfactory-enfants-01 | `Games/Satisfactory/Servers-Enfants/servers-docker-compose.yml` | oui | **basculée sur `main` le 2026-12-20** |
| satisfactory-jc-01 | `Games/Satisfactory/Servers-JC/servers-docker-compose.yml` | oui | **basculée sur `main` le 2026-12-21** |
| minecraft-ben-01 | `Games/_archive/Minecraft-Ben/` | oui, `feature/infra-traefik-ddns` (`50372fd`) | **retirée le 2026-12-19** : volumes archivés, stack supprimée ; volumes à supprimer au plus tôt le 2027-01-09 |
| subnautica-phil | `Games/_archive/Subnautica-Phil/` | oui, `feature/infra-traefik-ddns` (`4d07209`) | **retirée le 2026-12-19** : volumes archivés, stack supprimée ; volumes à supprimer au plus tôt le 2027-01-09 |
| audiobookshelf-01 | `Tools/audiobookshelf/docker-compose.yml` | oui | **basculée sur `main` le 2026-12-19** (réseau `proxy` créé, mêmes volumes) |
| porkbun-ddns | `Tools/porkbun-ddns/docker-compose.yml` | oui | **basculée sur `main` le 2026-12-19** (nouvelle image, secrets via KeePass) |
| pihole | `Tools/pihole/docker-compose.yml` | oui, `main` (2026-12-22) | fait : données copiées vers `pihole_etc` ; `feature/infra-traefik-ddns` supprimée (G6) |
| nginx-proxy-manager | `Tools/nginx-proxy-manager/docker-compose.yml` | oui, `main` (diaspola, 2026-12-22) | fait (§5) ; stack de shangrila arrêtée |
| arch-qbittorrent | `Tools/qbittorrent-vpn/docker-compose.yml` | oui (depuis le 2026-12-21) | **recréée depuis Git le 2026-12-21** (§4) ; `/data/compose/87` conservé |
| unifi | `Tools/unifi/docker-compose.yml` | oui, `main` (diaspola, 2026-12-22) | fait (§6) ; ancienne stack de pogrom arrêtée |
| zomboid | `Games/_archive/ProjectZomboid/` | non (docker run) | **retiré le 2026-12-20** : conteneur supprimé sans ses volumes ; volumes à supprimer au plus tôt le 2027-01-10 |
| mineos | `Games/_archive/MineOS/` | non (docker run) | **retiré le 2026-12-21** : conteneur supprimé sans son volume ; volume et réseau macvlan à supprimer au plus tôt le 2027-01-11 |
| *(CLI)* portainer | `Infra/portainer/docker-compose.yml` | non (docker run) | §7, hors Portainer |
