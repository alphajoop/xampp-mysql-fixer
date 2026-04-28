#!/bin/bash
# ============================================================
#  fix_xampp_mysql.sh — Réparateur intelligent MySQL / XAMPP
#  Compatible : Windows (Git Bash / WSL) + Linux + macOS
#  Usage      : bash scripts/fix_xampp_mysql.sh
#  Version    : 1.0.0
# ============================================================

# Couleurs
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}    $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}      $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}    $*"; }
log_error() { echo -e "${RED}[ERREUR]${NC}  $*"; }
log_step()  { echo -e "\n${BOLD}${CYAN}━━━  $*  ━━━${NC}"; }

# Fichier de log
LOG_FILE="logs/fix_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1
log_info "Log sauvegardé dans : $LOG_FILE"

# Détection OS & chemins XAMPP
detect_xampp() {
    log_step "Détection de l'environnement"

    if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || -n "$WINDIR" ]]; then
        OS="windows"
        for p in "/c/xampp" "/d/xampp" "/c/Program Files/xampp"; do
            [[ -d "$p/mysql" ]] && { XAMPP_DIR="$p"; break; }
        done
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="mac"
        XAMPP_DIR="/Applications/XAMPP"
    else
        OS="linux"
        XAMPP_DIR="/opt/lampp"
    fi

    if [[ -z "$XAMPP_DIR" || ! -d "$XAMPP_DIR" ]]; then
        log_warn "XAMPP introuvable automatiquement."
        read -rp "  Entrez le chemin XAMPP : " XAMPP_DIR
        [[ ! -d "$XAMPP_DIR" ]] && { log_error "Chemin invalide. Abandon."; exit 1; }
    fi

    MYSQL_DIR="$XAMPP_DIR/mysql"
    DATA_DIR="$MYSQL_DIR/data"
    BACKUP_DIR="$XAMPP_DIR/mysql_backup_$(date +%Y%m%d_%H%M%S)"

    log_ok "OS détecté    : $OS"
    log_ok "XAMPP         : $XAMPP_DIR"
    log_ok "Données MySQL : $DATA_DIR"
}

# 1. Port 3306 déjà utilisé ?
fix_port() {
    log_step "Étape 1 — Vérification du port 3306"

    local BLOCKED=""
    if command -v netstat &>/dev/null; then
        BLOCKED=$(netstat -ano 2>/dev/null | grep ":3306" | head -3)
    elif command -v ss &>/dev/null; then
        BLOCKED=$(ss -tlnp 2>/dev/null | grep ":3306" | head -3)
    fi

    if [[ -n "$BLOCKED" ]]; then
        log_warn "Port 3306 occupé :"
        echo "$BLOCKED"

        if [[ "$OS" == "windows" ]]; then
            PID=$(echo "$BLOCKED" | awk '{print $NF}' | head -1)
            if [[ -n "$PID" && "$PID" =~ ^[0-9]+$ ]]; then
                log_info "Arrêt du PID $PID..."
                taskkill //PID "$PID" //F &>/dev/null \
                    && log_ok "Processus $PID arrêté." \
                    || log_warn "Impossible d'arrêter $PID (relancez en Admin)."
            fi
        else
            PID=$(echo "$BLOCKED" | grep -oP 'pid=\K[0-9]+' | head -1)
            [[ -n "$PID" ]] && kill -9 "$PID" 2>/dev/null && log_ok "PID $PID arrêté."
        fi
    else
        log_ok "Port 3306 libre."
    fi
}

# 2. Fichiers de verrou / logs InnoDB corrompus
fix_lockfile() {
    log_step "Étape 2 — Suppression des fichiers de verrou InnoDB"

    local removed=0
    for f in "$DATA_DIR/ibdata1.lock" "$DATA_DIR/mysql.pid" "$DATA_DIR/aria_log_control"; do
        if [[ -f "$f" ]]; then
            rm -f "$f" && log_ok "Supprimé : $f" && ((removed++))
        fi
    done

    for lf in "$DATA_DIR"/ib_logfile*; do
        [[ -f "$lf" ]] && rm -f "$lf" && log_ok "Supprimé : $lf" && ((removed++))
    done

    [[ $removed -eq 0 ]] && log_info "Aucun fichier de verrou trouvé."
}

# 3. Vérification / restauration du dossier data
fix_data_dir() {
    log_step "Étape 3 — Vérification de l'intégrité du dossier data"

    local missing=0
    for f in "mysql" "performance_schema"; do
        [[ ! -d "$DATA_DIR/$f" ]] && { log_warn "Dossier manquant : $DATA_DIR/$f"; ((missing++)); }
    done

    if [[ $missing -gt 0 ]]; then
        log_warn "data/ semble corrompu — sauvegarde en cours..."
        cp -r "$DATA_DIR" "$BACKUP_DIR" && log_ok "Sauvegarde : $BACKUP_DIR"

        local ref=""
        for r in "$MYSQL_DIR/data.bak" "$MYSQL_DIR/backup" "$XAMPP_DIR/mysql/data.orig"; do
            [[ -d "$r" ]] && { ref="$r"; break; }
        done

        if [[ -n "$ref" ]]; then
            cp -r "$ref/mysql" "$DATA_DIR/" && \
            cp -r "$ref/performance_schema" "$DATA_DIR/" && \
            log_ok "Dossiers système restaurés depuis : $ref"
        else
            log_warn "Aucun backup de référence trouvé."
            log_warn "→ Copiez manuellement mysql/ et performance_schema/ depuis une install propre."
        fi
    else
        log_ok "Structure du dossier data correcte."
    fi
}

# 4. Permissions (Linux / Mac)
fix_permissions() {
    [[ "$OS" == "windows" ]] && return
    log_step "Étape 4 — Correction des permissions"
    chown -R "$(whoami)" "$DATA_DIR" 2>/dev/null && log_ok "Propriétaire corrigé."
    chmod -R 755 "$DATA_DIR" && log_ok "Permissions 755 appliquées."
}

# 5. Validation de my.ini / my.cnf
fix_config() {
    log_step "Étape 5 — Vérification de la configuration MySQL"

    local cfg=""
    for c in "$MYSQL_DIR/bin/my.ini" "$XAMPP_DIR/mysql/bin/my.ini" \
              "$MYSQL_DIR/my.cnf" "/etc/mysql/my.cnf"; do
        [[ -f "$c" ]] && { cfg="$c"; break; }
    done

    if [[ -z "$cfg" ]]; then
        log_warn "Fichier de configuration MySQL introuvable."; return
    fi

    log_info "Config : $cfg"
    local datadir_line
    datadir_line=$(grep -i "^datadir" "$cfg" 2>/dev/null | head -1)

    if [[ -n "$datadir_line" ]]; then
        log_info "datadir actuel : $datadir_line"
        local configured_path
        configured_path=$(echo "$datadir_line" | sed 's/datadir\s*=\s*//' | tr '\\' '/')
        if [[ "$configured_path" != *"$XAMPP_DIR"* ]]; then
            log_warn "datadir ne correspond pas ! Vérifiez : $cfg"
        else
            log_ok "datadir cohérent."
        fi
    fi
}

# 6. Tentative de démarrage MySQL
try_start_mysql() {
    log_step "Étape 6 — Tentative de démarrage de MySQL"

    if [[ "$OS" == "windows" ]]; then
        log_info "Sur Windows : lancez XAMPP Control Panel en Administrateur"
        log_info "puis cliquez Start à côté de MySQL."
    elif [[ "$OS" == "linux" ]]; then
        "$XAMPP_DIR/xampp" startmysql 2>/dev/null \
            && log_ok "MySQL démarré !" \
            || log_warn "Démarrage échoué — consultez : $DATA_DIR/*.err"
    elif [[ "$OS" == "mac" ]]; then
        sudo "$XAMPP_DIR/xampp" startmysql 2>/dev/null \
            && log_ok "MySQL démarré !" \
            || log_warn "Démarrage échoué — consultez : $DATA_DIR/*.err"
    fi
}

# 7. Rapport final
show_report() {
    log_step "Rapport & conseils complémentaires"
    echo ""
    echo -e "${BOLD}Si MySQL ne démarre toujours pas :${NC}"
    echo "  1. Lisez le journal d'erreurs :"
    echo "     $DATA_DIR/*.err"
    echo "  2. Cherchez la ligne [ERROR]"
    echo "  3. Causes fréquentes :"
    echo "     • Skype ou MySQL Service Windows bloquant le port 3306"
    echo "     • Windows Defender bloquant mysqld.exe → ajoutez une exclusion"
    echo "     • ibdata1 corrompu → restaurez data/ depuis une install propre"
    echo "     • RAM insuffisante → fermez d'autres applications"
    echo ""
    echo -e "${CYAN}Logs XAMPP :${NC}   bouton 'Logs' dans le panneau de contrôle"
    echo -e "${CYAN}Mode Admin :${NC}   clic droit xampp-control.exe → Exécuter en tant qu'administrateur"
    echo ""
    log_ok "Script terminé. Consultez $LOG_FILE pour l'historique complet."
}

# Main
main() {
    echo -e "${BOLD}${CYAN}"
    echo "╔══════════════════════════════════════════════════╗"
    echo "║   fix_xampp_mysql.sh — Réparateur MySQL v1.0.0  ║"
    echo "╚══════════════════════════════════════════════════╝"
    echo -e "${NC}"

    detect_xampp
    fix_port
    fix_lockfile
    fix_data_dir
    fix_permissions
    fix_config
    try_start_mysql
    show_report
}

main "$@"
