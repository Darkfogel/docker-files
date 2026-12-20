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
  Minecraft/MineOS/
  ProjectZomboid/Server-01/
  _archive/                   Barotrauma-Phil, Minecraft-Ben, Subnautica-Phil (ne pas déployer)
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
| mineos | `Games/Minecraft/MineOS/docker-compose.yml` | volume existant (macvlan) | diaspola |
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
- **Secrets** : jamais dans Git. Voir « Gestion des secrets » ci-dessous.
- **Images** : `latest` aujourd'hui, à épingler par digest avec `scripts/running-digests.sh`. Renovate propose ensuite
  les mises à jour en pull requests (serveurs de jeu : approbation manuelle).
- **Redémarrage** : `unless-stopped` partout (sauf exception documentée dans le fichier).
- **Réseau partagé** `proxy` (NPM ↔ services web) : créé sur diaspola le 2026-12-19 (`scripts/00-create-networks.sh`).
- **Archives** : `_archive/` = stacks retirées, gardées pour référence.
- **Git** : `main` = ce qui est déployé. Travail sur une branche, merge par pull request, tag `deploy-AAAA-MM-JJ`
  après chaque vague validée.
- Valider avant de pousser : la commande de MIGRATION.md §11 G2 (une ligne, sur diaspola, via l'image `docker:cli`).

## Accès de Claude Code à diaspola (lecture seule)

Claude Code lit l'état de diaspola par SSH avec une clé dédiée, bridée **côté serveur** :

- Poste : clé `~/.ssh/claude_diaspola_ro`, alias `diaspola-ro` dans `~/.ssh/config` ; autorisé sans confirmation
  dans `.claude/settings.local.json` (non versionné) : `Bash(ssh diaspola-ro:*)`.
- diaspola : `/usr/local/bin/claude-ro` (= [scripts/claude-ro.sh](scripts/claude-ro.sh)), imposé par
  `command="/usr/local/bin/claude-ro",restrict` dans `/root/.ssh/authorized_keys`. Liste blanche de commandes en
  lecture, exécution sans shell, secrets masqués dans la sortie, journal : `journalctl -t claude-ro`.
- **Toute écriture** (déployer, déplacer, supprimer, modifier) : Claude donne la commande, l'utilisateur l'exécute
  lui-même dans PuTTY.
- Révoquer : supprimer la ligne `claude-ro@…` de `/root/.ssh/authorized_keys`.

## Gestion des secrets

| Où | Quoi | Rôle |
|---|---|---|
| **KeePass** (KeePassXC) | les valeurs | source de vérité |
| **Portainer** (*Environment variables* de la stack) | les valeurs | copie de travail, saisie une fois |
| **Git** | les noms seulement (`.env.example`, `${VARIABLE}` dans le compose) | documentation |

**Une entrée KeePass par stack** (ex. « Docker / porkbun-ddns ») :
- un attribut personnalisé **protégé** par variable, au nom exact du compose (`APIKEY`, `SECRETAPIKEY`…) : valeur
  masquée, copiable seule ;
- un attribut protégé **`Environment`** contenant le bloc complet au format `.env`, prêt à coller :
  ```
  APIKEY=pk1_...
  SECRETAPIKEY=sk1_...
  ```
- dans les notes : où la clé a été générée (ex. « porkbun.com → Account → API Access ») et sa date.

Pas dans le champ *Notes* (non masqué), pas en pièce jointe `.env` (redevient un fichier en clair dès qu'on l'ouvre).

**Saisie dans Portainer** : *Environment variables* → *Advanced mode* → coller le contenu de `Environment`. Les valeurs
sont conservées par Portainer et réutilisées à chaque *Pull and redeploy* : rien à ressaisir.

Règles :
- **Aucun fichier de secrets sur disque** : pas de `.env` ni de `secrets.env` dans le dépôt local (Git les ignore,
  mais ils restent en clair) ; pas de « Load variables from .env file » dans Portainer.
- **Les variables d'environnement ne sont pas secrètes sur l'hôte** : visibles avec `docker inspect` par quiconque
  administre Docker ou Portainer. Acceptable pour un homelab à un seul administrateur.
- **La sauvegarde Portainer contient les secrets en clair** : la stocker comme une donnée sensible (MIGRATION.md §9).
- **Copie du coffre `.kdbx`** hors de diaspola et hors du NAS.
- **Rotation** : en cas de doute (clé copiée en clair, collée dans un log…), régénérer chez le fournisseur, mettre à
  jour KeePass puis Portainer, *Pull and redeploy*. Limiter les droits des clés (Porkbun : accès API activé pour
  `zetegenia.ca` seulement).
- Pas de Docker `secrets:` sans Swarm (simple fichier en clair sur l'hôte). Piste future si besoin : SOPS + age
  (secrets chiffrés dans Git).

## Déployer une stack (Portainer → Stacks → Add stack → Repository)

1. Name : la colonne « Stack » ci-dessus.
2. Repository URL / authentification : ce dépôt ; reference : `refs/heads/main`.
3. Compose path : la colonne « Compose path ».
4. Environment variables : *Advanced mode*, coller l'attribut `Environment` de l'entrée KeePass de la stack
   (noms attendus : `.env.example` du dossier).
5. *GitOps updates* : seulement pour `porkbun-ddns` et `audiobookshelf-01` (pas pour les jeux, Pi-hole, NPM, UniFi).
