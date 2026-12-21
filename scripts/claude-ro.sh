#!/bin/bash
# claude-ro : commande forcée de la clé SSH de Claude Code (LECTURE SEULE) sur diaspola.
#
# Installation (root) :
#   install -m 755 claude-ro.sh /usr/local/bin/claude-ro
#   ~/.ssh/authorized_keys :
#     command="/usr/local/bin/claude-ro",restrict ssh-ed25519 AAAA... claude-ro@...
#
# Principe :
#   - sshd exécute TOUJOURS ce script, quelle que soit la commande demandée (SSH_ORIGINAL_COMMAND).
#   - La commande est découpée en arguments par xargs (guillemets gérés), PUIS exécutée directement,
#     SANS shell : `;`, `|`, `$( )`, `>`… restent du texte passé en argument, jamais interprété.
#   - Seule une liste blanche de commandes et de sous-commandes en lecture est acceptée.
#   - La sortie est filtrée : les valeurs qui ressemblent à des secrets (KEY, PASS, PW, PWD, SECRET, TOKEN, AUTH, CREDENTIAL) sont masquées.
#   - Chaque commande (acceptée ou refusée) est journalisée : journalctl -t claude-ro
set -f -o pipefail
export LC_ALL=C.UTF-8 2>/dev/null

cmd="${SSH_ORIGINAL_COMMAND:-}"
log()  { logger -t claude-ro -- "$*" 2>/dev/null || true; }
deny() { echo "claude-ro: refusé ($1) : $cmd" >&2; log "REFUS ($1) : $cmd"; exit 126; }

[ -n "$cmd" ] || deny "commande vide"
case "$cmd" in *$'\n'*|*$'\r'*) deny "retour à la ligne";; esac
command -v xargs >/dev/null || deny "xargs absent"

# Découpage en arguments, sans shell (xargs gère '…' et "…" ; guillemet non fermé -> erreur -> refus)
mapfile -d '' -t a < <(printf '%s' "$cmd" | xargs -r printf '%s\0') || deny "découpage impossible"
wait $! || deny "guillemets invalides"
[ ${#a[@]} -gt 0 ] || deny "commande vide"
[[ "${a[0]}" == */* ]] && deny "chemin de commande interdit"

has() { local x; for x in "${a[@]:1}"; do [[ "$x" == $1 ]] && return 0; done; return 1; }
sub="${a[1]:-}"; sub2="${a[2]:-}"

case "${a[0]}" in
  docker)
    case "$sub" in
      ps|images|inspect|version|info|top|port|diff) ;;
      logs)    has '-f' || has '--follow' && deny "logs en continu" ;;
      stats)   has '--no-stream' || deny "stats sans --no-stream" ;;
      system)  [ "$sub2" = df ] || deny "docker system $sub2" ;;
      volume|network|image|container)
        case "$sub2" in
          ls|list|inspect|history|logs|top|port|diff) ;;
          *) deny "docker $sub $sub2" ;;
        esac
        [ "$sub2" = logs ] && { has '-f' || has '--follow'; } && deny "logs en continu" ;;
      *) deny "docker $sub" ;;
    esac ;;
  systemctl)
    case "$sub" in status|is-active|is-enabled|is-failed|list-units|list-unit-files|list-timers|show|cat) ;;
      *) deny "systemctl $sub" ;; esac ;;
  journalctl)
    has '-f' || has '--follow' && deny "journal en continu"
    for x in "${a[@]:1}"; do case "$x" in --vacuum*|--rotate|--flush|--sync|--relinquish-var|--smart-relinquish-var|--setup-keys|--update-catalog|--cursor-file*) deny "journalctl $x";; esac; done ;;
  resolvectl)
    case "$sub" in ""|status|query|dns|domain|statistics) ;; *) deny "resolvectl $sub" ;; esac ;;
  tdnf)
    case "$sub" in check-update|list|info|repolist|search) ;; *) deny "tdnf $sub" ;; esac ;;
  rpm)
    case "$sub" in -q*) ;; *) deny "rpm $sub" ;; esac ;;
  cat|head|tail)
    has '-f' || has '-F' || has '--follow*' && deny "lecture en continu"
    for x in "${a[@]:1}"; do
      case "$x" in
        -*|[0-9]*) ;;
        /etc/os-release|/etc/photon-release|/etc/resolv.conf|/etc/hostname|/etc/fstab|/boot/photon.cfg) ;;
        /etc/docker/daemon.json|/etc/systemd/*|/etc/yum.repos.d/*|/run/systemd/resolve/*|/proc/meminfo|/proc/cpuinfo|/proc/loadavg|/var/log/*) ;;
        *) deny "fichier hors liste : $x" ;;
      esac
      [[ "$x" == *..* ]] && deny "chemin avec .."
    done ;;
  ls|df|du|free|uptime|uname|hostname|findmnt|lsblk|date|whoami|id|nproc|crontab)
    [ "${a[0]}" = hostname ] && [ ${#a[@]} -gt 1 ] && deny "hostname avec argument"
    [ "${a[0]}" = date ] && [ ${#a[@]} -gt 1 ] && deny "date avec argument"
    [ "${a[0]}" = crontab ] && [ "$sub" != -l ] && deny "crontab $sub" ;;
  *) deny "commande non autorisée : ${a[0]}" ;;
esac

log "OK : $cmd"
# Exécution directe (pas de shell) ; masquage des secrets dans la sortie
"${a[@]}" 2>&1 | sed -E 's/([A-Za-z0-9_.-]*(key|pass|passwd|password|secret|token|pw|pwd|auth|credential)[A-Za-z0-9_.-]*(=|":[[:space:]]*"|:[[:space:]]+))[^"[:space:],]+/\1***/Ig'
