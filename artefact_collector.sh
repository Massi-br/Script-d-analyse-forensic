#!/usr/bin/env bash
# Auteur: Massinissa BRAHIMI
# Date: 02-10-2025
# Version: 1.0
# Description: Script de collecte d'artefacts forensiques simplifié.
# -*- coding: utf-8 -*-
# nom: collecte_forensique.sh
# prérequis: Le script doit être lancé en root pour collecter l'ensemble des artefacts.
# Usage: sudo ./collecte_forensique.sh sortie_archive.tar.gz
# Résultat: Un répertoire de collecte horodaté et une archive compressée contenant tous les artefacts.
set -o pipefail

# ---------------------------
# Fonctions utilitaires
# ---------------------------
log() {
    sym="$1"
    shift
    msg="$*"
    ts="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
    echo "[$ts] [$sym] $msg" | tee -a "$LOGFILE"
}

run_cmd() {
    cmd="$1"
    outfile="$2"
    exe=$(echo "$cmd" | awk '{print $1}')
    if command -v "$exe" >/dev/null 2>&1; then
        eval "$cmd" > "$outfile" 2>/dev/null
        log "[+]" "Collecte : $cmd -> $outfile"
    else
        log "[-]" "Commande introuvable : $cmd"
        echo "Commande introuvable : $cmd" > "$outfile"
    fi
}

# ---------------------------
# Vérifications initiales
# ---------------------------
if [ "$#" -ne 1 ]; then
    echo "[*] Usage: $0 <archive_name.tar.gz>"
    exit 1
fi

if [ "$(id -u)" -ne 0 ]; then
    echo "Ce script doit être exécuté en root (sudo) pour accéder à tous les artefacts."
    exit 2
fi

ARCHIVE_NAME="$1"
TIMESTAMP_UTC="$(date -u +"%Y%m%d_%H%M%S")"
OUTDIR="collecte_forensique_$TIMESTAMP_UTC"
mkdir -p "$OUTDIR"


LOGFILE="$OUTDIR/collecte_utc.log"
log "[*]" "Initialisation du journal -> $LOGFILE"
log "[*]" "Début de la collecte forensique -> $OUTDIR"

# ---------------------------
# 1. Horodatage & identité
# ---------------------------
log "[*]" "Collecte : horodatage & identité"
whoami > "$OUTDIR/current_user.txt"
id > "$OUTDIR/current_user_id.txt"
hostnamectl > "$OUTDIR/hostnamectl.txt" 2>/dev/null
hostname > "$OUTDIR/hostname.txt"
date -u > "$OUTDIR/timestamp_utc.txt"
uptime -p > "$OUTDIR/uptime.txt"
w > "$OUTDIR/w.txt"
who > "$OUTDIR/logged_users.txt"
last -n 200 > "$OUTDIR/last_logins.txt" 2>/dev/null
getent passwd > "$OUTDIR/passwd_all.txt"
getent group > "$OUTDIR/group_all.txt"
[ -f /etc/shadow ] && cat /etc/shadow > "$OUTDIR/shadow.txt" 2>/dev/null
[ -f /etc/sudoers ] && cat /etc/sudoers > "$OUTDIR/etc_sudoers.txt" 2>/dev/null
ls -l /etc/sudoers.d > "$OUTDIR/sudoers_d_list.txt" 2>/dev/null

# ---------------------------
# 2. Informations OS & paquets
# ---------------------------
log "[*]" "Collecte : OS, kernel, paquets"
uname -a > "$OUTDIR/uname_a.txt"
run_cmd "lsb_release -a" "$OUTDIR/lsb_release.txt"
[ -f /etc/os-release ] && cat /etc/os-release > "$OUTDIR/os_release.txt"
run_cmd "dpkg -l" "$OUTDIR/dpkg_list.txt"
run_cmd "rpm -qa" "$OUTDIR/rpm_list.txt"

# ---------------------------
# 3. Matériels, disques & montage
# ---------------------------
log "[*]" "Collecte : disques, partitions, mounts"
lsblk -a > "$OUTDIR/lsblk.txt"
blkid > "$OUTDIR/blkid.txt"
df -hT > "$OUTDIR/df_hT.txt"
mount > "$OUTDIR/mounts.txt"
cat /etc/fstab > "$OUTDIR/fstab.txt"
cat /proc/mounts > "$OUTDIR/proc_mounts.txt"

# ---------------------------
# 4. Réseau
# ---------------------------
log "[*]" "Collecte : configuration réseau et connexions"
ip addr > "$OUTDIR/ip_addr.txt"
ip route > "$OUTDIR/ip_route.txt"
ss -tulnp > "$OUTDIR/ss_listening.txt"
ss -antp > "$OUTDIR/ss_tcp_connections.txt"
ip neigh > "$OUTDIR/ip_neigh.txt"
arp -a > "$OUTDIR/arp_a.txt"
[ -f /etc/hosts ] && cat /etc/hosts > "$OUTDIR/etc_hosts.txt"
[ -f /etc/resolv.conf ] && cat /etc/resolv.conf > "$OUTDIR/resolv.conf"
run_cmd "iptables-save" "$OUTDIR/iptables_save.txt"
run_cmd "nft list ruleset" "$OUTDIR/nft_ruleset.txt"

# ---------------------------
# 5. Processus & fichiers ouverts
# ---------------------------
log "[*]" "Collecte : processus et fichiers ouverts"
ps auxww > "$OUTDIR/ps_aux.txt"
ps -efH > "$OUTDIR/ps_efH.txt"
run_cmd "pstree -a -p" "$OUTDIR/pstree.txt"
run_cmd "lsof -nP -w" "$OUTDIR/lsof_all.txt"

# ---------------------------
# 6. Services et journaux
# ---------------------------
log "[*]" "Collecte : services & journaux"
run_cmd "systemctl list-units --type=service --all" "$OUTDIR/systemctl_services.txt"
run_cmd "systemctl --failed --no-pager" "$OUTDIR/systemctl_failed.txt"
run_cmd "journalctl --no-pager -n 1000" "$OUTDIR/journalctl_latest_1000.txt"
ls -la /var/log > "$OUTDIR/var_log_list.txt" 2>/dev/null
find /var/log -type f -maxdepth 2 -exec ls -l {} \; > "$OUTDIR/var_log_files.txt" 2>/dev/null
tail -n 500 /var/log/auth.log > "$OUTDIR/auth_log_tail.txt" 2>/dev/null
tail -n 500 /var/log/syslog > "$OUTDIR/syslog_tail.txt" 2>/dev/null
tail -n 500 /var/log/messages > "$OUTDIR/messages_tail.txt" 2>/dev/null

# ---------------------------
# 7. Cron & tâches planifiées
# ---------------------------
log "[*]" "Collecte : cron & tâches planifiées"
crontab -l -u root > "$OUTDIR/cron_root.txt" 2>/dev/null
ls -la /etc/cron* > "$OUTDIR/etc_cron_list.txt" 2>/dev/null
cat /etc/crontab > "$OUTDIR/etc_crontab.txt" 2>/dev/null
[ -d /var/spool/cron ] || [ -d /var/spool/cron/crontabs ] && \
    ls -la /var/spool/cron* > "$OUTDIR/var_spool_cron.txt" 2>/dev/null
[ -d /var/spool/cron/crontabs ] && cat /var/spool/cron/crontabs/* > "$OUTDIR/var_spool_cron_crontabs.txt" 2>/dev/null

# ---------------------------
# 8. SSH & clés utilisateurs
# ---------------------------
log "[*]" "Collecte : SSH, clés et configs utilisateurs"
[ -f /etc/ssh/sshd_config ] && cat /etc/ssh/sshd_config > "$OUTDIR/sshd_config.txt"
[ -d /root/.ssh ] && ls -la /root/.ssh > "$OUTDIR/root_ssh_dir.txt"
[ -f /root/.ssh/authorized_keys ] && cat /root/.ssh/authorized_keys > "$OUTDIR/root_authorized_keys.txt"
while IFS=: read -r user _ uid gid homedir _; do
    [ -d "$homedir/.ssh" ] && ls -la "$homedir/.ssh" > "$OUTDIR/users_ssh_${user}_ls.txt" 2>/dev/null
    [ -f "$homedir/.ssh/authorized_keys" ] && cat "$homedir/.ssh/authorized_keys" > "$OUTDIR/users_ssh_${user}_authorized_keys.txt" 2>/dev/null
done < <(getent passwd)

# ---------------------------
# 9. Historiques shell
# ---------------------------
log "[*]" "Collecte : historiques shell"
while IFS=: read -r user _ uid gid homedir _; do
    if [ "$uid" -ge 1000 ] || [ "$user" = "root" ]; then
        [ -f "$homedir/.bash_history" ] && tail -n 500 "$homedir/.bash_history" > "$OUTDIR/history_${user}_bash.txt" 2>/dev/null
        [ -f "$homedir/.zsh_history" ] && tail -n 500 "$homedir/.zsh_history" > "$OUTDIR/history_${user}_zsh.txt" 2>/dev/null
        [ -f "$homedir/.config/fish/fish_history" ] && tail -n 500 "$homedir/.config/fish/fish_history" > "$OUTDIR/history_${user}_fish.txt" 2>/dev/null
    fi
done < <(getent passwd)

# ---------------------------
# 10. Hashs binaires & SUID/SGID
# ---------------------------
log "[*]" "Collecte : hashs de binaires critiques et SUID/SGID"
BINARIES=(/bin/bash /bin/ls /usr/bin/ssh /usr/bin/sudo /usr/sbin/sshd /usr/bin/ps /usr/bin/netstat)
for b in "${BINARIES[@]}"; do
    [ -f "$b" ] && sha256sum "$b" >> "$OUTDIR/binaries_hashes.txt" 2>/dev/null
    [ -f "$b" ] && ls -l "$b" >> "$OUTDIR/binaries_ls.txt" 2>/dev/null
done
find / -xdev -type f \( -perm -4000 -o -perm -2000 \) -ls > "$OUTDIR/suid_sgid_root.txt" 2>/dev/null

# ---------------------------
# 11. Fichiers suspects
# ---------------------------
log "[*]" "Collecte : fichiers suspects"
find /home /root /tmp /var -xdev -type f \( -iname '*.sh' -o -iname '*.py' -o -iname '*.pl' -o -iname '*.php' \) -maxdepth 4 -ls > "$OUTDIR/suspicious_scripts.txt" 2>/dev/null

# ---------------------------
# 12. Modules noyau & dmesg
# ---------------------------
log "[*]" "Collecte : modules noyau et dmesg"
run_cmd "lsmod" "$OUTDIR/lsmod.txt"
dmesg | tail -n 500 > "$OUTDIR/dmesg_tail.txt" 2>/dev/null

# ---------------------------
# 13. Configurations systèmes & sécurité
# ---------------------------
log "[*]" "Collecte : configurations systèmes & sécurité"
sysctl -a > "$OUTDIR/sysctl_all.txt" 2>/dev/null
[ -f /etc/selinux/config ] && cat /etc/selinux/config > "$OUTDIR/selinux_config.txt"
getenforce > "$OUTDIR/selinux_status.txt" 2>/dev/null

# ---------------------------
# 14. Virtualisation / conteneurs
# ---------------------------
log "[*]" "Collecte : virtualisation / conteneurs"
run_cmd "systemd-detect-virt -v" "$OUTDIR/virt_detect.txt"
cat /proc/1/cgroup > "$OUTDIR/proc_1_cgroup.txt" 2>/dev/null
ps -o pid,cmd -p 1 > "$OUTDIR/proc_1_cmd.txt" 2>/dev/null
run_cmd "docker ps -a" "$OUTDIR/docker_ps.txt"
run_cmd "podman ps -a" "$OUTDIR/podman_ps.txt"

# ---------------------------
# 15. Permissions & ACL
# ---------------------------
log "[*]" "Collecte : permissions, ACL et sticky bits"
getfacl -R /etc > "$OUTDIR/getfacl_etc.txt" 2>/dev/null
find / -xdev -type d -perm -1000 -ls > "$OUTDIR/sticky_dirs.txt" 2>/dev/null

# ---------------------------
# 16. Résumé & checksum
# ---------------------------
find "$OUTDIR" -type f -print > "$OUTDIR/files_collected.txt"
log "[+]" "Nombre de fichiers collectés: $(wc -l < "$OUTDIR/files_collected.txt")"

# ---------------------------
# 17. Archivage
# ---------------------------
tar -C "$(dirname "$OUTDIR")" -czf "$ARCHIVE_NAME" "$(basename "$OUTDIR")" 2>>"$LOGFILE" || log "[-]" "Erreur lors de la création de l'archive $ARCHIVE_NAME"
sha256sum "$ARCHIVE_NAME" > "$OUTDIR/${ARCHIVE_NAME}.sha256" 2>&1
log "[+]" "Archive créée : $ARCHIVE_NAME"
log "[+]" "Checksum disponible dans: $OUTDIR/${ARCHIVE_NAME}.sha256"
log "[+]" "Collecte terminée. Tous les artefacts sont dans : $OUTDIR"
log "[+]" "Consultez $LOGFILE pour l'historique complet des opérations (UTC)."
log "[+]" "Analyse terminé."
exit 0
