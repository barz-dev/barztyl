#!/usr/bin/env bash
set -Eeuo pipefail

# Barztyl installer: full menu-driven Panel + Wings installer.
# Behaviour follows the familiar community Pterodactyl installer flow,
# adapted for Barztyl (Pterodactyl Panel v2 fork) and Wings.

CHANNEL="${BARZTYL_INSTALLER_CHANNEL:-stable}"
if [[ "$CHANNEL" == "canary" ]]; then
  BRANCH="canary"
  SCRIPT_RELEASE="canary"
else
  CHANNEL="stable"
  BRANCH="main"
  SCRIPT_RELEASE="stable"
fi

REPO_URL="https://github.com/barz-dev/barztyl.git"
RAW_BASE="https://raw.githubusercontent.com/barz-dev/barztyl"
PANEL_DIR="/var/www/barztyl"
LOG_PATH="/var/log/barztyl-installer.log"
PHP_VERSION="8.3"
NODE_MAJOR="22"

COLOR_YELLOW=$'\033[1;33m'
COLOR_GREEN=$'\033[0;32m'
COLOR_RED=$'\033[0;31m'
COLOR_NC=$'\033[0m'

OS=""; OS_VER=""; OS_VER_MAJOR=""; OS_CODENAME=""; ARCH=""; CPU_ARCHITECTURE=""
CACHE_SERVICE="redis-server"; PHP_BIN="/usr/bin/php8.3"; WEB_USER="www-data"
PANEL_VERSION=""; WINGS_VERSION=""

# Panel answers
FQDN=""; MYSQL_DB=""; MYSQL_USER=""; MYSQL_PASSWORD=""
TIMEZONE=""; EMAIL=""; TELEMETRY="true"
USER_EMAIL=""; USER_USERNAME=""; USER_FIRSTNAME=""; USER_LASTNAME=""; USER_PASSWORD=""
ASSUME_SSL=false; CONFIGURE_LETSENCRYPT=false; CONFIGURE_FIREWALL=false
PANEL_INSTALLED_IN_SESSION=false
USER_MODE=false
PANEL_UPDATED=false
BARZTYL_PORT_EXPLICIT=false
[[ -n "${BARZTYL_PORT:-}" ]] && BARZTYL_PORT_EXPLICIT=true
BARZTYL_PORT="${BARZTYL_PORT:-8000}"

# Wings answers
INSTALL_MARIADB=false; WINGS_FQDN=""; WINGS_EMAIL=""
CONFIGURE_DBHOST=false; CONFIGURE_DB_FIREWALL=false
MYSQL_DBHOST_HOST="127.0.0.1"; MYSQL_DBHOST_USER="pterodactyluser"; MYSQL_DBHOST_PASSWORD=""

output() { printf '* %s\n' "$*"; }
success() { echo; output "${COLOR_GREEN}SUCCESS${COLOR_NC}: $*"; echo; }
error() { echo; printf '* %sERROR%s: %s\n' "$COLOR_RED" "$COLOR_NC" "$*" >&2; echo; }
warning() { echo; output "${COLOR_YELLOW}WARNING${COLOR_NC}: $*"; echo; }
brake() { local n="${1:-62}" i; for ((i=0;i<n;i++)); do printf '#'; done; echo; }
is_yes() { [[ "${1:-}" =~ ^[Yy]([Ee][Ss])?$ ]]; }
hyperlink() { printf '\e]8;;%s\a%s\e]8;;\a' "$1" "$1"; }


# --- Container support: no systemd (PID 1 is not systemd) ---
HAS_SYSTEMD=false
if [[ "$(cat /proc/1/comm 2>/dev/null)" == "systemd" && -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
  HAS_SYSTEMD=true
fi
svc_manual_start() {
  local svc="$1"
  case "$svc" in
    redis-server|redis) pgrep -x redis-server >/dev/null || redis-server --daemonize yes >/dev/null 2>&1 || service redis-server start || true ;;
    valkey|valkey-server) pgrep -x valkey-server >/dev/null || valkey-server --daemonize yes >/dev/null 2>&1 || service valkey-server start || true ;;
    mariadb|mysql) pgrep -x mariadbd >/dev/null || pgrep -x mysqld >/dev/null || { mkdir -p /run/mysqld; chown mysql:mysql /run/mysqld 2>/dev/null || true; service mariadb start || service mysql start || (mysqld_safe --user=mysql >/var/log/barztyl-mariadb.log 2>&1 &); } ;;
    nginx) if pgrep -x nginx >/dev/null; then nginx -t && nginx -s reload || true; else nginx || service nginx start || true; fi ;;
    cron|crond) pgrep -x cron >/dev/null || pgrep -x crond >/dev/null || cron || crond || service cron start || true ;;
    php*-fpm|php-fpm) pgrep -f php-fpm >/dev/null || service "$svc" start || "$svc" --daemonize || php-fpm --daemonize || true ;;
    barztyl-queue) pgrep -f "artisan queue:work" >/dev/null || (cd "$PANEL_DIR" 2>/dev/null && nohup "$PHP_BIN" artisan queue:work --queue=high,standard,low --sleep=3 --tries=3 >/var/log/barztyl-queue.log 2>&1 &) || true ;;
    docker) pgrep -x dockerd >/dev/null || (nohup dockerd >/var/log/barztyl-dockerd.log 2>&1 &); sleep 3 ;;
    wings) pgrep -x wings >/dev/null || (nohup /usr/local/bin/wings >/var/log/barztyl-wings.log 2>&1 &) || true ;;
    firewalld) warning "firewalld skipped: no systemd in this container." ;;
    *) service "$svc" start || true ;;
  esac
}
svc_manual_stop() {
  local svc="$1"
  case "$svc" in
    nginx) nginx -s quit 2>/dev/null || pkill -x nginx || true ;;
    wings) pkill -x wings || true ;;
    docker) pkill -x dockerd || true ;;
    barztyl-queue) pkill -f "artisan queue:work" || true ;;
    *) service "$svc" stop || true ;;
  esac
}
systemctl() {
  if [[ "$HAS_SYSTEMD" == true ]]; then command systemctl "$@"; return $?; fi
  local action="${1:-}"; shift || true
  case "$action" in
    daemon-reload|disable|cat) return 0 ;;
    is-active) [[ "${1:-}" == "--quiet" ]] && shift; pgrep -f "${1:-}" >/dev/null ;;
    status) echo "$* (container mode, no systemd)"; return 0 ;;
    start|restart|reload)
      local svc; for svc in "$@"; do [[ "$svc" == --* ]] && continue; if [[ "$action" == restart ]]; then svc_manual_stop "$svc"; sleep 1; fi; svc_manual_start "$svc"; done ;;
    stop) local svc; for svc in "$@"; do [[ "$svc" == --* ]] && continue; svc_manual_stop "$svc"; done ;;
    enable)
      local now=false svc; for svc in "$@"; do [[ "$svc" == --now ]] && now=true; done
      if [[ "$now" == true ]]; then for svc in "$@"; do [[ "$svc" == --* ]] && continue; svc_manual_start "$svc"; done; fi ;;
    *) return 0 ;;
  esac
}

require_root() {
  if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1 && sudo -v 2>/dev/null; then
      output "Not running as root. Re-running automatically with sudo -i ..."
      local script_path="${BASH_SOURCE[0]:-$0}"
      if [[ -f "$script_path" ]]; then
        exec sudo -i bash "$script_path" "$@"
      else
        exec sudo -i bash -c "bash <(curl -s $RAW_BASE/$BRANCH/install.sh)"
      fi
    fi
    warning "No root/sudo available. Switching to container user mode (panel in $HOME/barztyl, SQLite, PHP built-in server, no systemd/nginx/MariaDB/Redis)."
    USER_MODE=true
    PANEL_DIR="$HOME/barztyl"
    LOG_PATH="$HOME/.barztyl-installer.log"
    PHP_BIN="$(command -v php8.3 || command -v php || echo php)"
    WEB_USER="$(id -un)"
    CONFIGURE_FIREWALL=false; CONFIGURE_LETSENCRYPT=false; ASSUME_SSL=false
  fi
  if [[ -z "${HOME:-}" ]]; then
    error "HOME must be set before running this script."
    exit 1
  fi
  if ! command -v curl >/dev/null 2>&1; then
    echo "* curl is required in order for this script to work."
    echo "* install using apt (Debian and derivatives) or yum/dnf (Rocky/AlmaLinux)"
    exit 1
  fi
  mkdir -p "$(dirname "$LOG_PATH")"
  touch "$LOG_PATH"
}

# Root container without systemd: bind port 80 directly so the panel domain
# reaches the panel without nginx. Only used by the container fallback paths;
# the normal root/systemd flow is unchanged.
container_fallback_port() {
  if [[ ${EUID:-$(id -u)} -eq 0 && "$BARZTYL_PORT_EXPLICIT" == false ]]; then
    BARZTYL_PORT=80
  fi
}

detect_os() {
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    OS="${ID,,}"; OS_VER="${VERSION_ID:-}"; OS_CODENAME="${VERSION_CODENAME:-}"
  else
    error "Unsupported OS"
    exit 1
  fi
  OS_VER_MAJOR="${OS_VER%%.*}"
  CPU_ARCHITECTURE="$(uname -m)"
  case "$CPU_ARCHITECTURE" in
    x86_64) ARCH="amd64" ;;
    arm64|aarch64) ARCH="arm64" ;;
    *) error "Only x86_64 and arm64 are supported!"; exit 1 ;;
  esac

  local supported=false
  case "$OS:$OS_VER_MAJOR" in
    ubuntu:22|ubuntu:24|ubuntu:26|debian:12|debian:13|rocky:8|rocky:9|rocky:10|almalinux:8|almalinux:9|almalinux:10)
      supported=true ;;
  esac
  if [[ "$supported" != true ]]; then
    output "$OS $OS_VER is not supported"
    error "Unsupported OS"
    exit 1
  fi

  if [[ "$OS" == "rocky" || "$OS" == "almalinux" ]]; then
    PHP_BIN="/usr/bin/php"
    WEB_USER="nginx"
    CACHE_SERVICE="redis"
    [[ "$OS_VER_MAJOR" == "10" ]] && CACHE_SERVICE="valkey"
  else
    export DEBIAN_FRONTEND=noninteractive
    PHP_BIN="/usr/bin/php${PHP_VERSION}"
    WEB_USER="www-data"
    CACHE_SERVICE="redis-server"
  fi
}

latest_wings_version() {
  if [[ -z "$WINGS_VERSION" ]]; then
    WINGS_VERSION="$(curl -fsSL https://api.github.com/repos/pterodactyl/wings/releases/latest 2>/dev/null | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1 || true)"
    [[ -n "$WINGS_VERSION" ]] || WINGS_VERSION="latest"
  fi
}

panel_version() {
  if [[ -z "$PANEL_VERSION" ]]; then
    local sha
    sha="$(git ls-remote "$REPO_URL" "refs/heads/$BRANCH" 2>/dev/null | awk '{print substr($1,1,7)}' || true)"
    if [[ -n "$sha" ]]; then
      PANEL_VERSION="Barztyl $BRANCH@$sha"
    else
      PANEL_VERSION="Barztyl $BRANCH"
    fi
  fi
}

welcome() {
  local kind="${1:-}"
  if [[ "$kind" == "panel" ]]; then
    output "Retrieving Panel version information..."
    panel_version
  elif [[ "$kind" == "wings" ]]; then
    output "Retrieving Wings release information..."
    latest_wings_version
  fi
  brake 70
  output "Barztyl panel installation script @ $SCRIPT_RELEASE"
  output ""
  output "Copyright (C) 2027, Barz Dev"
  output "https://github.com/barz-dev/barztyl"
  output ""
  output "This script is not associated with the official Pterodactyl Project."
  output ""
  output "Running $OS version $OS_VER."
  if [[ "$kind" == "panel" ]]; then
    output "Selected barz-dev/barztyl is $PANEL_VERSION"
  elif [[ "$kind" == "wings" ]]; then
    output "Latest pterodactyl/wings is $WINGS_VERSION"
  fi
  brake 70
}

valid_email() {
  [[ ${#1} -le 191 && "$1" =~ ^[A-Za-z0-9_+-]+(\.[A-Za-z0-9_+-]+)*@([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}$ ]]
}
is_ip() {
  local a="$1" p
  a="${a#[}"; a="${a%]}"
  if [[ "$a" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    IFS=. read -r -a parts <<<"$a"
    for p in "${parts[@]}"; do ((10#$p <= 255)) || return 1; done
    return 0
  fi
  [[ "$a" == *:* && "$a" =~ ^[0-9a-fA-F:]+$ ]]
}
valid_hostname() {
  if is_ip "$1"; then return 0; fi
  [[ ${#1} -le 253 && ! "$1" =~ ^[0-9.]+$ && "$1" =~ ^([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)*[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.?$ ]] || {
    error "Enter a valid hostname or IP address."
    return 1
  }
}
valid_db_id() {
  [[ "$1" =~ ^[a-zA-Z0-9_]+$ && ${#1} -le 64 ]] || {
    error "Database names and usernames must contain only letters, numbers and underscores (maximum 64 characters)."
    return 1
  }
}
valid_username() {
  [[ "$1" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]+[a-zA-Z0-9]$ && ${#1} -le 191 ]] || {
    error "Username must be 3-191 characters, start and end with a letter or number, and contain only letters, numbers, dashes, underscores and periods."
    return 1
  }
}
valid_name() {
  [[ "$1" =~ [^[:space:]] && ! "$1" =~ [[:cntrl:]] && ${#1} -le 191 ]] || {
    error "Name must be 1-191 characters without control characters."
    return 1
  }
}
valid_admin_password() {
  [[ ${#1} -ge 8 && "$1" =~ [^[:space:]] && ! "$1" =~ [[:cntrl:]] ]] || {
    error "Admin password must contain at least 8 characters and cannot be blank or contain control characters."
    return 1
  }
}
valid_db_password() {
  [[ "$1" =~ [^[:space:]] && "$1" != *"'"* && "$1" != *'"'* && "$1" != *\\* && "$1" != *'$'* && ! "$1" =~ [[:cntrl:]] ]] || {
    error "Panel database password cannot be blank or contain quotes, backslashes, dollar signs or control characters."
    return 1
  }
}
gen_passwd() {
  local length="${1:-32}"
  openssl rand -base64 96 | tr -dc 'A-Za-z0-9' | cut -c1-"$length"
}

required_input() {
  local var="$1" prompt="$2" errmsg="${3:-}" default="${4:-}" result=""
  while [[ -z "$result" ]]; do
    printf '* %s' "$prompt"
    read -r result
    if [[ -z "$result" && -n "$default" ]]; then
      result="$default"
    elif [[ -z "$result" && -n "$errmsg" ]]; then
      error "$errmsg"
    fi
  done
  printf -v "$var" '%s' "$result"
}
email_input() {
  local var="$1" prompt="$2" errmsg="$3" default="${4:-}" result=""
  while ! valid_email "$result"; do
    printf '* %s' "$prompt"
    read -r result
    [[ -z "$result" && -n "$default" ]] && result="$default"
    valid_email "$result" || error "$errmsg"
  done
  printf -v "$var" '%s' "$result"
}
password_input() {
  local var="$1" prompt="$2" errmsg="$3" default="${4:-}" result="" char
  while [[ -z "$result" ]]; do
    printf '* %s' "$prompt"
    result=""
    while IFS= read -r -s -n1 char; do
      [[ -z "$char" ]] && { printf '\n'; break; }
      if [[ "$char" == $'\x7f' ]]; then
        if [[ -n "$result" ]]; then result="${result%?}"; printf '\b \b'; fi
      else
        result+="$char"; printf '*'
      fi
    done
    [[ -z "$result" && -n "$default" ]] && result="$default"
    [[ -z "$result" ]] && error "$errmsg"
  done
  printf -v "$var" '%s' "$result"
}

update_repos() {
  case "$OS" in
    ubuntu|debian) output "Updating package repositories..."; apt-get update -y ;;
    rocky|almalinux) output "Skipping repository update (handled automatically on $OS)." ;;
  esac
}
install_packages() {
  case "$OS" in
    ubuntu|debian)
      apt-get install -y "$@" || {
        warning "Package installation failed. Repairing apt state and retrying once..."
        apt-get install -f -y || true
        apt-get update -y || true
        apt-get install -y "$@"
      }
      ;;
    rocky|almalinux)
      dnf install -y "$@" || {
        warning "Package installation failed. Cleaning dnf metadata and retrying once..."
        dnf clean all || true
        dnf install -y "$@"
      }
      ;;
  esac
}

ask_firewall() {
  local var="$1" answer=""
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    printf '* Do you want to automatically configure UFW (firewall)? (y/N): '
  else
    printf '* Do you want to automatically configure firewall-cmd (firewall)? (y/N): '
  fi
  read -r answer
  if is_yes "$answer"; then printf -v "$var" '%s' true; else printf -v "$var" '%s' false; fi
}
install_firewall() {
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    output ""; output "Installing Uncomplicated Firewall (UFW)"
    command -v ufw >/dev/null 2>&1 || { update_repos; install_packages ufw; }
    if ufw --force enable; then
      success "Enabled Uncomplicated Firewall (UFW)"
    else
      CONFIGURE_FIREWALL=false
      warning "UFW could not be enabled on this host (missing kernel/iptables modules). Continuing without automatic firewall configuration; open required ports in your provider/host firewall."
    fi
  else
    output ""; output "Installing FirewallD"
    command -v firewall-cmd >/dev/null 2>&1 || install_packages firewalld
    if systemctl enable --now firewalld >/dev/null; then
      success "Enabled FirewallD"
    else
      CONFIGURE_FIREWALL=false
      warning "FirewallD could not be enabled on this host. Continuing without automatic firewall configuration; open required ports in your provider/host firewall."
    fi
  fi
}
firewall_allow() {
  [[ "$CONFIGURE_FIREWALL" == true ]] || return 0
  local port
  for port in "$@"; do
    if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
      ufw allow "$port"
    else
      firewall-cmd --zone=public --add-port="${port}/tcp" --permanent
    fi
  done
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then ufw --force reload; else firewall-cmd --reload -q; fi
}
ask_letsencrypt() {
  if [[ "$CONFIGURE_FIREWALL" == false ]]; then
    warning "Let's Encrypt requires port 80/443 to be opened! You have opted out of the automatic firewall configuration; use this at your own risk (if port 80/443 is closed, the script will fail)!"
  fi
  printf '* Do you want to automatically configure HTTPS using Let'\''s Encrypt? (y/N): '
  local answer; read -r answer
  if is_yes "$answer"; then CONFIGURE_LETSENCRYPT=true; else CONFIGURE_LETSENCRYPT=false; fi
}
verify_fqdn() {
  local host="$1" resolved public_ip answer
  host="${host#[}"; host="${host%]}"
  resolved="$(getent ahosts "$host" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ' || true)"
  public_ip="$(curl -fsSL --max-time 5 https://api.ipify.org 2>/dev/null || true)"
  output "Verifying FQDN $host..."
  [[ -n "$resolved" ]] && output "DNS resolves to: $resolved"
  [[ -n "$public_ip" ]] && output "This server public IP appears to be: $public_ip"
  if [[ -z "$resolved" || ( -n "$public_ip" && " $resolved " != *" $public_ip "* ) ]]; then
    warning "FQDN does not appear to resolve to this server yet. Let's Encrypt may fail."
    printf '* Continue anyway? (y/N): '
    read -r answer
    is_yes "$answer"
  else
    success "FQDN verified."
  fi
}

check_arch_panel() {
  if [[ "$ARCH" != "amd64" ]]; then
    warning "Detected CPU architecture $CPU_ARCHITECTURE"
    warning "Using any other architecture than 64 bit (x86_64) will cause problems."
    printf '* Are you sure you want to proceed? (y/N): '
    local answer; read -r answer
    is_yes "$answer" || { error "Installation aborted!"; exit 1; }
  fi
}
check_virt() {
  output "Installing virt-what..."
  update_repos
  install_packages virt-what
  local virt
  virt="$(virt-what 2>/dev/null || true)"
  case "$virt" in
    *openvz*|*lxc*)
      warning "Unsupported type of virtualization detected. Please consult with your hosting provider whether your server can run Docker or not. Proceed at your own risk."
      printf '* Are you sure you want to proceed? (y/N): '
      local answer; read -r answer
      is_yes "$answer" || { error "Installation aborted!"; exit 1; }
      ;;
    *) [[ -n "$virt" ]] && warning "Virtualization: $virt detected." ;;
  esac
  success "System is compatible with docker"
}

mariadb_cmd() {
  if command -v mariadb >/dev/null 2>&1; then command mariadb "$@"; else command mysql "$@"; fi
}
check_db_connection() {
  mariadb_cmd -u root -e "SELECT 1;" >/dev/null || {
    error "Cannot connect to MariaDB as root. Configure root access in $HOME/.my.cnf before running the installer."
    return 1
  }
}
create_db_user() {
  local user="$1" pass="$2" host="${3:-127.0.0.1}"
  pass="${pass//\'/\'\'}"
  output "Creating database user $user..."
  mariadb_cmd -u root -e "SET SESSION sql_mode = 'NO_BACKSLASH_ESCAPES'; CREATE USER IF NOT EXISTS '$user'@'$host' IDENTIFIED BY '$pass'; ALTER USER '$user'@'$host' IDENTIFIED BY '$pass'; FLUSH PRIVILEGES;"
  output "Database user $user created"
}
grant_privileges() {
  local db="$1" user="$2" host="${3:-127.0.0.1}" ident="\`$db\`"
  [[ "$db" == "*" ]] && ident="*"
  output "Granting all privileges on $db to $user..."
  mariadb_cmd -u root -e "GRANT ALL PRIVILEGES ON $ident.* TO '$user'@'$host' WITH GRANT OPTION; FLUSH PRIVILEGES;"
  output "Privileges granted"
}
create_database() {
  local db="$1" user="$2" host="${3:-127.0.0.1}"
  output "Creating database $db..."
  mariadb_cmd -u root -e "CREATE DATABASE IF NOT EXISTS \`$db\`;"
  grant_privileges "$db" "$user" "$host"
  output "Database $db created"
}

# ---------------- Panel UI ----------------
ask_assume_ssl() {
  output "Let's Encrypt is not going to be automatically configured by this script (user opted out)."
  output "You can assume SSL to use an nginx HTTPS configuration with your own certificate."
  output "Place your certificate at /etc/ssl/$FQDN.pem and its private key at /etc/ssl/$FQDN.key before starting nginx."
  output "After installation, run nginx -t && systemctl restart nginx once both certificate files are in place."
  printf '* Assume SSL or not? (y/N): '
  local answer; read -r answer
  if is_yes "$answer"; then ASSUME_SSL=true; else ASSUME_SSL=false; fi
}
ask_telemetry() {
  output "Pterodactyl Panel collects anonymous telemetry data to help steer the development."
  output "More Info: https://docs.pterodactyl.io/v2/panel/additional-configuration#telemetry"
  printf '* Enable sending anonymous telemetry data? (yes/no) [yes]: '
  local answer; read -r answer
  if [[ -z "$answer" ]] || is_yes "$answer"; then TELEMETRY=true; else TELEMETRY=false; fi
}
panel_summary() {
  brake 62
  output "Barztyl panel $PANEL_VERSION with nginx on $OS"
  output "Database name: $MYSQL_DB"
  output "Database user: $MYSQL_USER"
  output "Database password: (censored)"
  output "Timezone: $TIMEZONE"
  output "Email: $EMAIL"
  output "User email: $USER_EMAIL"
  output "Username: $USER_USERNAME"
  output "First name: $USER_FIRSTNAME"
  output "Last name: $USER_LASTNAME"
  output "User password: (censored)"
  output "Hostname/FQDN: $FQDN"
  output "Configure Firewall? $CONFIGURE_FIREWALL"
  output "Configure Let's Encrypt? $CONFIGURE_LETSENCRYPT"
  output "Assume SSL? $ASSUME_SSL"
  output "Telemetry: $TELEMETRY"
  brake 62
}
panel_goodbye() {
  brake 62
  output "Panel installation completed"
  output ""
  if [[ "$FQDN" == *.boxd.sh ]]; then
    output "Your panel should be accessible from https://$FQDN"
    output "boxd terminates HTTPS and forwards plain HTTP to nginx port 443."
  elif [[ "$ASSUME_SSL" == true && "$CONFIGURE_LETSENCRYPT" == false ]]; then
    output "You have opted in to use SSL, but not via Let's Encrypt automatically. Your panel will not work until SSL has been configured."
    output "Place your certificate at /etc/ssl/$FQDN.pem and its private key at /etc/ssl/$FQDN.key, then run nginx -t && systemctl restart nginx."
  else
    output "Your panel should be accessible from $(hyperlink "$FQDN")"
  fi
  output ""
  if [[ "$CONFIGURE_FIREWALL" == false ]]; then
    echo -e "* ${COLOR_RED}Note${COLOR_NC}: If you haven't configured your firewall, ports 80 and 443 needs to be open."
  fi
  brake 62; echo
}

panel_ui() {
  if [[ -d "$PANEL_DIR" ]]; then
    if [[ -f "$PANEL_DIR/.env" ]]; then
      warning "An existing Barztyl installation was detected."
      output "[1] Resume / repair / update (keep credentials and data)"
      output "[2] Reinstall fresh (reset database and enter new credentials)"
      output "[3] Cancel"
      printf '* Choose 1-3 [1]: '
      local resume_answer; read -r resume_answer
      case "${resume_answer:-1}" in
        1) panel_resume_ui; return ;;
        2) panel_reinstall; return ;;
        *) error "Installation aborted."; exit 1 ;;
      esac
    fi
    error "An existing Panel installation was detected. This script only supports fresh installations."
    output "You can remove existing installations by running the uninstall script."
    exit 1
  fi
  welcome panel
  check_arch_panel

  output "Database configuration."
  output ""
  output "This will be the credentials used for communication between the MySQL"
  output "database and the panel. You do not need to create the database"
  output "before running this script, the script will do that for you."
  output ""
  while true; do required_input MYSQL_DB "Database name (panel): " "" "panel"; valid_db_id "$MYSQL_DB" && break; done
  while true; do required_input MYSQL_USER "Database username (pterodactyl): " "" "pterodactyl"; valid_db_id "$MYSQL_USER" && break; done
  local rand_pw; rand_pw="$(gen_passwd 64)"
  while true; do
    password_input MYSQL_PASSWORD "Password (press enter to use randomly generated password): " "MySQL password cannot be empty" "$rand_pw"
    valid_db_password "$MYSQL_PASSWORD" && break
  done

  output "List of valid timezones here $(hyperlink "https://www.php.net/manual/en/timezones.php")"
  while [[ -z "$TIMEZONE" ]]; do
    printf '* Select timezone [Asia/Jakarta]: '
    local tz; read -r tz
    tz="${tz:-Asia/Jakarta}"
    # Normalize common lowercase input.
    case "$(printf '%s' "$tz" | tr '[:upper:]' '[:lower:]')" in
      asia/jakarta) tz="Asia/Jakarta" ;;
      asia/makassar) tz="Asia/Makassar" ;;
      asia/jayapura) tz="Asia/Jayapura" ;;
      europe/stockholm) tz="Europe/Stockholm" ;;
      utc) tz="UTC" ;;
    esac
    # Minimal VPS images may not have tzdata installed yet, so do not rely
    # only on /usr/share/zoneinfo. Accept standard Region/City names; PHP
    # validates the final value during panel configuration.
    if [[ "$tz" == "UTC" || "$tz" =~ ^[A-Za-z_]+(/[A-Za-z0-9_+-]+)+$ ]]; then
      TIMEZONE="$tz"
    else
      error "Invalid timezone. Try again."
    fi
  done

  email_input EMAIL "Provide the email address that will be used to configure Let's Encrypt and Barztyl: " "Email cannot be empty or invalid"
  email_input USER_EMAIL "Email address for the initial admin account [$EMAIL]: " "Email cannot be empty or invalid" "$EMAIL"
  while true; do required_input USER_USERNAME "Username for the initial admin account: " "Username cannot be empty"; valid_username "$USER_USERNAME" && break; done
  while true; do required_input USER_FIRSTNAME "First name for the initial admin account: " "Name cannot be empty"; valid_name "$USER_FIRSTNAME" && break; done
  while true; do required_input USER_LASTNAME "Last name for the initial admin account: " "Name cannot be empty"; valid_name "$USER_LASTNAME" && break; done
  while true; do password_input USER_PASSWORD "Password for the initial admin account: " "Password cannot be empty"; valid_admin_password "$USER_PASSWORD" && break; done

  brake 72
  while true; do
    printf '* Set the FQDN of this panel (panel.example.com): '
    read -r FQDN
    valid_hostname "$FQDN" && break
  done
  FQDN="${FQDN%.}"
  if [[ "$FQDN" == *:* && "$FQDN" != '['*']' ]]; then FQDN="[$FQDN]"; fi

  local ssl_available=false
  if ! is_ip "$FQDN" && [[ "$FQDN" != "localhost" ]]; then
    ssl_available=true
  else
    warning "* Let's Encrypt will not be available for IP addresses."
    output "To use Let's Encrypt, you must use a valid domain name."
  fi

  if [[ "$USER_MODE" == true || "$HAS_SYSTEMD" == false || "$FQDN" == *.boxd.sh || "$(hostname -f 2>/dev/null || hostname)" == *boxd* ]]; then
    CONFIGURE_FIREWALL=false
    CONFIGURE_LETSENCRYPT=false
    ASSUME_SSL=false
    output "Container/boxd mode: firewall and Let's Encrypt skipped. Detected boxd.sh proxy: HTTPS is terminated by boxd and forwarded as plain HTTP to port 443."
  else
    ask_firewall CONFIGURE_FIREWALL
    if [[ "$ssl_available" == true ]]; then
      ask_letsencrypt
      [[ "$CONFIGURE_LETSENCRYPT" == false ]] && ask_assume_ssl
    fi
    if [[ "$CONFIGURE_LETSENCRYPT" == true || "$ASSUME_SSL" == true ]]; then
      verify_fqdn "$FQDN" || { error "Installation aborted."; exit 1; }
    fi
  fi
  ask_telemetry
  panel_summary
  printf '\n* Initial configuration completed. Continue with installation? (y/N): '
  local confirm; read -r confirm
  if is_yes "$confirm"; then
    panel_install
    PANEL_INSTALLED_IN_SESSION=true
    panel_goodbye
  else
    error "Installation aborted."
    exit 1
  fi
}

# ---------------- Panel installer ----------------
ubuntu_php_repo() {
  install_packages software-properties-common apt-transport-https ca-certificates gnupg
  add-apt-repository universe -y || true
  if [[ "$OS_VER_MAJOR" == "22" ]]; then
    LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php
  elif [[ "$OS_VER_MAJOR" == "26" ]]; then
    debian_php_repo
  fi
}
debian_php_repo() {
  install_packages dirmngr ca-certificates apt-transport-https lsb-release gnupg
  mkdir -p /etc/apt/keyrings
  curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor --yes -o /etc/apt/keyrings/php.gpg
  echo "deb [signed-by=/etc/apt/keyrings/php.gpg] https://packages.sury.org/php/ $(lsb_release -sc) main" > /etc/apt/sources.list.d/php.list
}
el_php_repo() {
  install_packages policycoreutils selinux-policy selinux-policy-targeted epel-release
  if [[ "$OS_VER_MAJOR" != "10" ]]; then
    install_packages "https://rpms.remirepo.net/enterprise/remi-release-${OS_VER_MAJOR}.rpm"
    dnf module enable -y php:remi-8.3
    if ! command -v mariadbd >/dev/null 2>&1; then dnf module enable -y mariadb:10.11; fi
  fi
}
panel_dependencies() {
  output "Installing dependencies for $OS $OS_VER..."
  update_repos
  if [[ "$CONFIGURE_FIREWALL" == true ]]; then
    install_firewall
    output "Opening ports: 22 (SSH), 80 (HTTP) and 443 (HTTPS)"
    firewall_allow 22 80 443
    [[ "$CONFIGURE_FIREWALL" == true ]] && success "Firewall ports opened!"
  fi

  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    if [[ "$OS" == "ubuntu" ]]; then
      ubuntu_php_repo
      if [[ "$OS_VER_MAJOR" == "22" ]] && ! command -v mariadbd >/dev/null 2>&1; then
        curl -fsSL https://downloads.mariadb.com/MariaDB/mariadb_repo_setup | bash -s -- --mariadb-server-version=mariadb-10.11 --skip-maxscale --skip-tools
      fi
    else
      debian_php_repo
    fi
    update_repos
    install_packages \
      "php${PHP_VERSION}" "php${PHP_VERSION}-cli" "php${PHP_VERSION}-common" "php${PHP_VERSION}-gd" \
      "php${PHP_VERSION}-mysql" "php${PHP_VERSION}-mbstring" "php${PHP_VERSION}-bcmath" "php${PHP_VERSION}-xml" \
      "php${PHP_VERSION}-fpm" "php${PHP_VERSION}-curl" "php${PHP_VERSION}-zip" "php${PHP_VERSION}-intl" \
      mariadb-common mariadb-server mariadb-client nginx redis-server zip unzip tar git cron
    [[ "$CONFIGURE_LETSENCRYPT" == true ]] && install_packages certbot python3-certbot-nginx
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
    install_packages nodejs
    systemctl enable --now "$CACHE_SERVICE" "php${PHP_VERSION}-fpm" nginx mariadb cron
  else
    el_php_repo
    install_packages \
      php php-common php-fpm php-cli php-mysqlnd php-gd php-mbstring php-pdo php-zip \
      php-bcmath php-xml php-opcache php-process php-sodium php-intl \
      mariadb mariadb-server nginx "$CACHE_SERVICE" zip unzip tar git cronie
    [[ "$CONFIGURE_LETSENCRYPT" == true ]] && install_packages certbot python3-certbot-nginx
    setsebool -P httpd_can_network_connect 1 || true
    setsebool -P httpd_execmem 1 || true
    setsebool -P httpd_unified 1 || true
    cat > /etc/php-fpm.d/www-barztyl.conf <<'EOF'
[barztyl]
user = nginx
group = nginx
listen = /var/run/php-fpm/barztyl.sock
listen.owner = nginx
listen.group = nginx
listen.mode = 0660
pm = dynamic
pm.max_children = 25
pm.start_servers = 5
pm.min_spare_servers = 5
pm.max_spare_servers = 10
chdir = /
EOF
    curl -fsSL https://rpm.nodesource.com/setup_22.x | bash -
    install_packages nodejs
    systemctl enable --now "$CACHE_SERVICE" php-fpm nginx mariadb crond
  fi
  success "Dependencies installed!"
}
install_composer() {
  output "Installing composer.."
  curl -fsSL https://getcomposer.org/installer | "$PHP_BIN" -- --2 --install-dir=/usr/local/bin --filename=composer
  success "Composer installed!"
}
download_panel() {
  output "Downloading Barztyl panel files .. "
  mkdir -p /var/www
  git clone --branch "$BRANCH" --depth 1 "$REPO_URL" "$PANEL_DIR"
  cd "$PANEL_DIR"
  chmod -R 755 storage bootstrap/cache
  cp .env.example .env
  success "Downloaded Barztyl panel files!"
}

build_frontend() {
  if npm run build; then return 0; fi
  warning "Frontend build failed (likely low container memory). Retrying with low-memory Node settings..."
  NODE_OPTIONS="--max-old-space-size=768" CI=true npm run build || {
    warning "Retrying once more with 512MB heap..."
    NODE_OPTIONS="--max-old-space-size=512" CI=true npm run build
  }
}

panel_composer_deps() {
  output "Installing composer dependencies.."
  export COMPOSER_ALLOW_SUPERUSER=1
  "$PHP_BIN" /usr/local/bin/composer install --no-dev --optimize-autoloader || {
    warning "Composer install failed. Clearing cache and retrying..."
    "$PHP_BIN" /usr/local/bin/composer clear-cache || true
    "$PHP_BIN" /usr/local/bin/composer install --no-dev --optimize-autoloader
  }
  "$PHP_BIN" /usr/local/bin/composer check-platform-reqs --no-dev
  success "Installed composer dependencies!"
  output "Building Barztyl frontend.."
  npm ci --include=dev || {
    warning "npm ci is not supported by the current lockfile/state. Falling back to npm install..."
    npm install --include=dev
  }
  build_frontend
  success "Built Panel frontend!"
}
configure_panel() {
  output "Configuring environment.."
  local app_url="http://$FQDN"
  [[ "$ASSUME_SSL" == true || "$CONFIGURE_LETSENCRYPT" == true || "$FQDN" == *.boxd.sh ]] && app_url="https://$FQDN"
  "$PHP_BIN" artisan key:generate --force
  "$PHP_BIN" artisan p:environment:setup \
    --author="$EMAIL" --url="$app_url" --timezone="$TIMEZONE" \
    --cache="redis" --session="redis" --queue="redis" \
    --redis-host="localhost" --redis-pass="null" --redis-port="6379" \
    --telemetry="$TELEMETRY" --settings-ui=true
  "$PHP_BIN" artisan p:environment:database \
    --host="127.0.0.1" --port="3306" --database="$MYSQL_DB" \
    --username="$MYSQL_USER" --password="$MYSQL_PASSWORD"
  "$PHP_BIN" artisan migrate --seed --force
  "$PHP_BIN" artisan p:user:make \
    --email="$USER_EMAIL" --username="$USER_USERNAME" \
    --name-first="$USER_FIRSTNAME" --name-last="$USER_LASTNAME" \
    --password="$USER_PASSWORD" --admin=1
  success "Configured environment!"
}
panel_permissions() {
  chown -R "$WEB_USER:$WEB_USER" "$PANEL_DIR"
  chmod -R 775 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache"
}
panel_cron() {
  output "Installing cronjob.. "
  local line="* * * * * $PHP_BIN $PANEL_DIR/artisan schedule:run >> /dev/null 2>&1"
  local limits_line="*/5 * * * * $PHP_BIN $PANEL_DIR/artisan barztyl:enforce-limits >> /dev/null 2>&1"
  { crontab -l 2>/dev/null | grep -vF "$PANEL_DIR/artisan schedule:run" | grep -vF "barztyl:enforce-limits" || true; echo "$line"; echo "$limits_line"; } | crontab -
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then systemctl enable --now cron; else systemctl enable --now crond; fi
  success "Cronjob installed!"
}
panel_queue() {
  output "Installing queue service.."
  cat > /etc/systemd/system/barztyl-queue.service <<EOF
[Unit]
Description=Barztyl Queue Worker
After=${CACHE_SERVICE}.service
Requires=${CACHE_SERVICE}.service

[Service]
User=${WEB_USER}
Group=${WEB_USER}
Restart=always
ExecStart=${PHP_BIN} ${PANEL_DIR}/artisan queue:work --queue=high,standard,low,default --sleep=3 --tries=3 --timeout=60

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable --now barztyl-queue
  success "Installed queue service!"
}
configure_nginx() {
  output "Configuring nginx .."
  local socket config_dir enabled_dir config_file
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    socket="/run/php/php${PHP_VERSION}-fpm.sock"
    config_dir="/etc/nginx/sites-available"; enabled_dir="/etc/nginx/sites-enabled"
    config_file="$config_dir/barztyl.conf"
    rm -f "$enabled_dir/default"
  else
    socket="/var/run/php-fpm/barztyl.sock"
    config_dir="/etc/nginx/conf.d"; enabled_dir="$config_dir"
    config_file="$config_dir/barztyl.conf"
  fi

  if [[ "$ASSUME_SSL" == true && "$CONFIGURE_LETSENCRYPT" == false ]]; then
    cat > "$config_file" <<EOF
server {
    listen 80;
    server_name ${FQDN};
    return 301 https://\$host\$request_uri;
}
server {
    listen 443 ssl http2;
    server_name ${FQDN};
    root ${PANEL_DIR}/public;
    index index.php;
    charset utf-8;
    client_max_body_size 100m;
    ssl_certificate /etc/ssl/${FQDN}.pem;
    ssl_certificate_key /etc/ssl/${FQDN}.key;
    ssl_protocols TLSv1.2 TLSv1.3;
    location ^~ /api/servers/ { proxy_pass http://127.0.0.1:8080; proxy_http_version 1.1; proxy_set_header Upgrade \$http_upgrade; proxy_set_header Connection "upgrade"; proxy_set_header Host \$host; proxy_set_header Origin http://127.0.0.1; proxy_read_timeout 86400; }
    location = /api/system { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; }
    location ^~ /upload/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; client_max_body_size 0; }
    location ^~ /download/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; }
    location / { add_header Cache-Control "no-store, no-cache, must-revalidate" always; try_files \$uri \$uri/ /index.php?\$query_string; }
    location ^~ /assets/ { add_header Cache-Control "public, max-age=31536000, immutable" always; try_files \$uri =404; }
    location ^~ /videos/ { add_header Cache-Control "no-cache" always; try_files \$uri =404; }
    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:${socket};
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        include fastcgi_params;
    }
    location ~ /\.(?!well-known).* { deny all; }
}
EOF
  else
    cat > "$config_file" <<EOF
server {
    listen 80;
    listen 443;
    server_name ${FQDN};
    root ${PANEL_DIR}/public;
    index index.php;
    charset utf-8;
    client_max_body_size 100m;
    location ^~ /api/servers/ { proxy_pass http://127.0.0.1:8080; proxy_http_version 1.1; proxy_set_header Upgrade \$http_upgrade; proxy_set_header Connection "upgrade"; proxy_set_header Host \$host; proxy_set_header Origin http://127.0.0.1; proxy_read_timeout 86400; }
    location = /api/system { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; }
    location ^~ /upload/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; client_max_body_size 0; }
    location ^~ /download/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host \$host; }
    location / { add_header Cache-Control "no-store, no-cache, must-revalidate" always; try_files \$uri \$uri/ /index.php?\$query_string; }
    location ^~ /assets/ { add_header Cache-Control "public, max-age=31536000, immutable" always; try_files \$uri =404; }
    location ^~ /videos/ { add_header Cache-Control "no-cache" always; try_files \$uri =404; }
    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:${socket};
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        include fastcgi_params;
    }
    location ~ /\.(?!well-known).* { deny all; }
}
EOF
  fi
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    ln -sfn "$config_file" "$enabled_dir/barztyl.conf"
  fi
  if [[ "$FQDN" == *.boxd.sh || "$(hostname -f 2>/dev/null || hostname)" == *boxd* || ( "$ASSUME_SSL" == false && "$CONFIGURE_LETSENCRYPT" == false ) ]]; then
    nginx -t
    systemctl restart nginx
  fi
  success "Nginx configured!"
}
panel_letsencrypt() {
  local failed=false
  output "Configuring Let's Encrypt..."
  certbot --nginx --redirect --no-eff-email --email "$EMAIL" -d "$FQDN" || failed=true
  if [[ ! -d "/etc/letsencrypt/live/$FQDN/" || "$failed" == true ]]; then
    warning "The process of obtaining a Let's Encrypt certificate failed!"
    printf '* Still assume SSL? (y/N): '
    local answer; read -r answer
    if is_yes "$answer"; then
      ASSUME_SSL=true; CONFIGURE_LETSENCRYPT=false; configure_nginx
    else
      ASSUME_SSL=false; CONFIGURE_LETSENCRYPT=false
      sed -i "s@^APP_URL=.*@APP_URL=http://$FQDN@" "$PANEL_DIR/.env"
      cd "$PANEL_DIR"
      "$PHP_BIN" artisan config:clear
      "$PHP_BIN" artisan queue:restart || true
      configure_nginx
      nginx -t && systemctl restart nginx
    fi
  else
    success "The process of obtaining a Let's Encrypt certificate succeeded!"
  fi
}

ensure_splash_video() {
  # Manual upload wins: never overwrite public/videos/barztyl-splash.mp4 if it exists.
  if [[ ! -s "$PANEL_DIR/public/videos/barztyl-splash.mp4" && -f "$PANEL_DIR/public/videos/barztyl-splash.mp4.b64" ]]; then
    mkdir -p "$PANEL_DIR/public/videos"
    base64 -d "$PANEL_DIR/public/videos/barztyl-splash.mp4.b64" > "$PANEL_DIR/public/videos/barztyl-splash.mp4" 2>/dev/null || true
  fi
}


user_panel_install() {
  output "Container user mode: installing panel without root/systemd..."
  local missing=()
  for cmd in git curl unzip; do command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd"); done
  command -v "$PHP_BIN" >/dev/null 2>&1 || missing+=("php8.3/php")
  command -v node >/dev/null 2>&1 || missing+=("node")
  command -v npm >/dev/null 2>&1 || missing+=("npm")
  if [[ ${#missing[@]} -gt 0 ]]; then
    error "Container user mode needs these already installed (no root to apt install): ${missing[*]}"
    error "Ask the container provider to include PHP 8.3, Node 22, git, curl, unzip, or use a root VPS for the full installer."
    exit 1
  fi
  mkdir -p "$HOME/.local/bin"
  if [[ ! -f "$HOME/.local/bin/composer.phar" ]]; then
    curl -fsSL https://getcomposer.org/installer | "$PHP_BIN" -- --2 --install-dir="$HOME/.local/bin" --filename=composer.phar
  fi
  if [[ -d "$PANEL_DIR/.git" ]]; then
    git -C "$PANEL_DIR" pull --ff-only || { git -C "$PANEL_DIR" fetch origin "$BRANCH" && git -C "$PANEL_DIR" reset --hard "origin/$BRANCH"; }
  else
    git clone --branch "$BRANCH" --depth 1 "$REPO_URL" "$PANEL_DIR"
  fi
  cd "$PANEL_DIR"
  [[ -f .env ]] || cp .env.example .env
  mkdir -p database storage/framework/cache storage/framework/sessions storage/framework/views bootstrap/cache
  touch database/database.sqlite
  "$PHP_BIN" "$HOME/.local/bin/composer.phar" install --no-dev --optimize-autoloader
  if [[ -f public/assets-prebuilt.tar.gz.b64 ]]; then
    # Container memory is often too small for the Vite/SDK build (OOM core dump),
    # so container mode uses the prebuilt frontend shipped in the repo.
    # The normal root/systemd flow still builds from source, unchanged.
    output "Using prebuilt frontend for container mode (skipping npm build)..."
    base64 -d public/assets-prebuilt.tar.gz.b64 | tar -xzf - -C public
  elif [[ -d node_modules && -f public/assets/manifest.json && "$PANEL_UPDATED" != true ]]; then
    output "Frontend already built and panel code unchanged, skipping npm install/build."
  else
    [[ -d node_modules ]] || npm ci --include=dev || npm install --include=dev
    build_frontend
  fi
  local app_url="http://$FQDN"
  [[ "$FQDN" == *.boxd.sh ]] && app_url="https://$FQDN"
  # Use | as the sed delimiter: values contain / (timezone, paths) and @ (email).
  sed -i \
    -e "s|^APP_URL=.*|APP_URL=$app_url|" \
    -e "s|^APP_TIMEZONE=.*|APP_TIMEZONE=$TIMEZONE|" \
    -e "s|^DB_CONNECTION=.*|DB_CONNECTION=sqlite|" \
    -e "s|^DB_DATABASE=.*|DB_DATABASE=$PANEL_DIR/database/database.sqlite|" \
    -e "s|^CACHE_STORE=.*|CACHE_STORE=file|" \
    -e "s|^CACHE_DRIVER=.*|CACHE_DRIVER=file|" \
    -e "s|^SESSION_DRIVER=.*|SESSION_DRIVER=file|" \
    -e "s|^QUEUE_CONNECTION=.*|QUEUE_CONNECTION=sync|" \
    -e "s|^MAIL_MAILER=.*|MAIL_MAILER=log|" \
    -e "s|^APP_SERVICE_AUTHOR=.*|APP_SERVICE_AUTHOR=$EMAIL|" .env
  grep -q '^APP_KEY=base64:' .env || "$PHP_BIN" artisan key:generate --force
  if ! "$PHP_BIN" -m | grep -qi '^pdo_sqlite$' || ! command -v sqlite3 >/dev/null 2>&1; then
    # Container fallback uses SQLite; the driver and the sqlite3 CLI (Laravel
    # shells out to it to load the schema dump) are not in the normal panel deps.
    if [[ "$(id -u)" == "0" ]] && command -v apt-get >/dev/null 2>&1; then
      output "Installing PHP SQLite driver for container mode..."
      apt-get update -y || true
      DEBIAN_FRONTEND=noninteractive apt-get install -y "php${PHP_VERSION}-sqlite3" sqlite3 || DEBIAN_FRONTEND=noninteractive apt-get install -y php-sqlite3 sqlite3 || true
    fi
  fi
  if ! "$PHP_BIN" -m | grep -qi '^pdo_sqlite$'; then
    error "PHP pdo_sqlite driver is missing. Install php${PHP_VERSION}-sqlite3 (or ask the container provider to include it), then re-run the installer."
    exit 1
  fi
  # A half-created SQLite file (migrations table only, from a failed run)
  # blocks Laravel from loading database/schema/sqlite-schema.sql. Reset it
  # when there is no users table yet, i.e. no real panel data to lose.
  if ! DB_DATABASE="$PANEL_DIR/database/database.sqlite" "$PHP_BIN" -r '$db=new PDO("sqlite:".getenv("DB_DATABASE")); exit($db->query("SELECT count(*) FROM sqlite_master WHERE type=\"table\" AND name=\"users\"")->fetchColumn() ? 0 : 1);' 2>/dev/null; then
    rm -f database/database.sqlite
    touch database/database.sqlite
  fi
  "$PHP_BIN" artisan migrate --seed --force
  local user_count
  user_count="$("$PHP_BIN" artisan tinker --execute='echo \Pterodactyl\Models\User::count();' 2>/dev/null | tail -n1 || echo 0)"
  USER_EMAIL="${USER_EMAIL:-$EMAIL}"
  if [[ "$user_count" == "0" && -n "$USER_EMAIL" ]]; then
    # Resume mode carries "(existing)" placeholders, but the SQLite database
    # is empty, so ask for the admin identity like a fresh install does.
    local answer=""
    read -rp "* Admin email [$USER_EMAIL]: " answer; [[ -n "$answer" ]] && USER_EMAIL="$answer"
    [[ -z "$USER_USERNAME" || "$USER_USERNAME" == "(existing)" ]] && USER_USERNAME="barz"
    read -rp "* Admin username [$USER_USERNAME]: " answer; [[ -n "$answer" ]] && USER_USERNAME="$answer"
    [[ -z "$USER_FIRSTNAME" || "$USER_FIRSTNAME" == "(existing)" ]] && USER_FIRSTNAME="barz"
    read -rp "* Admin first name [$USER_FIRSTNAME]: " answer; [[ -n "$answer" ]] && USER_FIRSTNAME="$answer"
    [[ -z "$USER_LASTNAME" || "$USER_LASTNAME" == "(existing)" ]] && USER_LASTNAME="dev"
    read -rp "* Admin last name [$USER_LASTNAME]: " answer; [[ -n "$answer" ]] && USER_LASTNAME="$answer"
    if [[ -z "$USER_PASSWORD" ]]; then
      warning "The SQLite database is still empty, so the admin account must be created now."
      while true; do password_input USER_PASSWORD "Password for the initial admin account: " "Password cannot be empty"; valid_admin_password "$USER_PASSWORD" && break; done
    fi
    if ! "$PHP_BIN" artisan p:user:make --email="$USER_EMAIL" --username="$USER_USERNAME" --name-first="$USER_FIRSTNAME" --name-last="$USER_LASTNAME" --password="$USER_PASSWORD" --admin=1; then
      error "Failed to create the admin account. Fix the error above and re-run the installer."
      exit 1
    fi
  fi
  ensure_splash_video
  "$PHP_BIN" artisan optimize:clear || true
  # Cloudflare Tunnel setup (container only): log in via cloudflared CLI
  # once, then create the tunnel + DNS route automatically so the panel
  # keeps its domain across restarts. A pasted named-tunnel token also
  # works; with neither, a temporary quick tunnel is used.
  mkdir -p "$HOME/.local/bin" "$HOME/.cloudflared"
  if [[ ! -x "$HOME/.local/bin/cloudflared" ]]; then
    case "$(uname -m)" in x86_64) cf_arch=amd64 ;; aarch64|arm64) cf_arch=arm64 ;; *) cf_arch="" ;; esac
    [[ -n "$cf_arch" ]] && curl -fsSL "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$cf_arch" -o "$HOME/.local/bin/cloudflared" && chmod +x "$HOME/.local/bin/cloudflared" || true
  fi
  if [[ -x "$HOME/.local/bin/cloudflared" && ! -s "$HOME/.barztyl-tunnel-token" && ! -f "$HOME/.cloudflared/cert.pem" ]]; then
    output "Login Cloudflare sekarang biar domain $FQDN tetap selamanya (restart nggak ganti URL)."
    read -rp "* Login Cloudflare via CLI? [Y/n]: " cf_answer
    if [[ ! "$cf_answer" =~ ^[Nn] ]]; then
      output "Buka link yang muncul, login, pilih domain kamu, lalu balik ke sini."
      "$HOME/.local/bin/cloudflared" tunnel login || warning "Cloudflare login belum selesai; fallback quick tunnel."
    fi
  fi
  if [[ -x "$HOME/.local/bin/cloudflared" && -f "$HOME/.cloudflared/cert.pem" ]]; then
    "$HOME/.local/bin/cloudflared" tunnel create barztyl >/dev/null 2>&1 || true
    tunnel_id="$(basename "$(ls "$HOME"/.cloudflared/*.json 2>/dev/null | head -n1)" .json)"
    if [[ -n "$tunnel_id" && "$tunnel_id" != "." ]]; then
      cat > "$HOME/.cloudflared/config.yml" <<EOF
tunnel: $tunnel_id
credentials-file: $HOME/.cloudflared/$tunnel_id.json
ingress:
  - hostname: $FQDN
    service: http://127.0.0.1:$BARZTYL_PORT
  - service: http_status:404
EOF
      "$HOME/.local/bin/cloudflared" tunnel route dns --overwrite-dns barztyl "$FQDN" || warning "DNS route gagal; hapus record lama $FQDN di Cloudflare lalu rerun."
      success "Cloudflare Tunnel siap: https://$FQDN"
    fi
  fi
  cat > "$HOME/start-barztyl.sh" <<EOS
#!/usr/bin/env bash
cd "$PANEL_DIR"
export PHP_CLI_SERVER_WORKERS=4
pkill -f "artisan serve.*--port=$BARZTYL_PORT" 2>/dev/null || true
if [ "$BARZTYL_PORT" = "80" ]; then
  nginx -s quit 2>/dev/null || true
  sleep 1
  pkill -x nginx 2>/dev/null || true
  sleep 1
fi
setsid nohup "$PHP_BIN" artisan serve --host=0.0.0.0 --port=$BARZTYL_PORT --no-reload > "$HOME/barztyl-panel.log" 2>&1 < /dev/null &
echo "Barztyl running on port $BARZTYL_PORT (log: $HOME/barztyl-panel.log)"
# Container-only: expose the panel through a Cloudflare quick tunnel (no
# account/key needed), because container providers often block port 80
# behind their own nginx basic-auth proxy.
mkdir -p "$HOME/.local/bin"
if [ ! -x "$HOME/.local/bin/cloudflared" ]; then
  case "\$(uname -m)" in
    x86_64) cf_arch=amd64 ;;
    aarch64|arm64) cf_arch=arm64 ;;
    *) cf_arch="" ;;
  esac
  if [ -n "\$cf_arch" ]; then
    curl -fsSL "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-\$cf_arch" -o "$HOME/.local/bin/cloudflared" && chmod +x "$HOME/.local/bin/cloudflared" || true
  fi
fi
if [ -x "$HOME/.local/bin/cloudflared" ]; then
  pkill -f "cloudflared tunnel" 2>/dev/null || true
  sleep 1
  : > "$HOME/barztyl-tunnel.log"
  if [ -f "$HOME/.cloudflared/config.yml" ]; then
    setsid nohup "$HOME/.local/bin/cloudflared" tunnel --no-autoupdate --config "$HOME/.cloudflared/config.yml" run > "$HOME/barztyl-tunnel.log" 2>&1 < /dev/null &
    echo "https://$FQDN" > "$HOME/barztyl-tunnel-url.txt"
    echo "Barztyl tunnel URL: https://$FQDN (named tunnel, domain fixed)"
  elif [ -s "$HOME/.barztyl-tunnel-token" ]; then
    # Named tunnel: domain stays fixed across restarts.
    setsid nohup "$HOME/.local/bin/cloudflared" tunnel --no-autoupdate run --token "\$(cat "$HOME/.barztyl-tunnel-token")" > "$HOME/barztyl-tunnel.log" 2>&1 < /dev/null &
    echo "https://$FQDN" > "$HOME/barztyl-tunnel-url.txt"
    echo "Barztyl tunnel URL: https://$FQDN (named tunnel, domain fixed)"
  else
    setsid nohup "$HOME/.local/bin/cloudflared" tunnel --no-autoupdate --url "http://127.0.0.1:$BARZTYL_PORT" > "$HOME/barztyl-tunnel.log" 2>&1 < /dev/null &
    for _ in \$(seq 1 15); do
      sleep 2
      tunnel_url="\$(grep -oE 'https://[a-z0-9-]+\\.trycloudflare\\.com' "$HOME/barztyl-tunnel.log" | head -n1 || true)"
      [ -n "\$tunnel_url" ] && break
    done
    if [ -n "\${tunnel_url:-}" ]; then
      echo "\$tunnel_url" > "$HOME/barztyl-tunnel-url.txt"
      echo "Barztyl tunnel URL: \$tunnel_url"
    else
      echo "Cloudflare tunnel did not report a URL yet; see $HOME/barztyl-tunnel.log"
    fi
  fi
fi
EOS
  chmod +x "$HOME/start-barztyl.sh"
  bash "$HOME/start-barztyl.sh"
  local health_ok=false
  for _ in 1 2 3 4 5; do
    sleep 2
    if curl -fsS -o /dev/null --max-time 10 "http://127.0.0.1:$BARZTYL_PORT/"; then health_ok=true; break; fi
  done
  if [[ "$health_ok" == true ]]; then
    success "Panel health check passed on port $BARZTYL_PORT."
  else
    warning "Panel started but health check failed. Last panel log lines:"
    tail -n 30 "$HOME/barztyl-panel.log" || true
    ss -tlnp 2>/dev/null | grep -E ":$BARZTYL_PORT\\b" || true
  fi
  output "Container user mode done. Panel: $app_url (port $BARZTYL_PORT). Restart anytime: bash ~/start-barztyl.sh"
  echo ""
  echo "##############################################################"
  echo "* MODE CONTAINER (panel-only) - baca ini dulu:"
  echo "*"
  echo "* - Panel jalan, tapi Wings/Docker TIDAK bisa jalan di container"
  echo "*   biasa (butuh root/privileged: cgroups, network, iptables)."
  echo "* - Artinya server TIDAK bisa di-create/start dari panel ini"
  echo "*   selama belum ada node yang tersambung."
  echo "* - Biar bisa create/start server: tambah node manual dari"
  echo "*   mesin lain yang punya akses root (VPS root/systemd),"
  echo "*   install Wings di sana, lalu sambungkan ke panel ini"
  echo "*   lewat Admin -> Nodes -> Create Node + Configuration."
  echo "* - Fitur panel lain tetap jalan: login, user, global chat,"
  echo "*   support ticket, MCP, leaderboard, resource limits."
  echo "* - Panel jalan sebagai proses background. Kalau container"
  echo "*   restart, jalanin lagi: bash ~/start-barztyl.sh"
  echo "* - Akses publik lewat Cloudflare Tunnel (otomatis di start"
  echo "*   script). Login Cloudflare sekali biar domain tetap;"
  echo "*   tanpa login, URL trycloudflare ganti tiap restart."
  echo "##############################################################"
}

panel_install() {
  if [[ "$USER_MODE" == true ]]; then user_panel_install; return; fi
  output "Starting installation.. this might take a while!"
  panel_dependencies
  if ! check_db_connection; then
    if [[ "$HAS_SYSTEMD" == false ]]; then
      warning "MariaDB root access unavailable in this container. Falling back to SQLite container panel mode (no MariaDB/Redis/systemd needed)."
      USER_MODE=true
      container_fallback_port
      user_panel_install
      return
    fi
    exit 1
  fi
  install_composer
  download_panel
  if [[ "$FQDN" == *.boxd.sh || "$(hostname -f 2>/dev/null || hostname)" == *boxd* || ( "$CONFIGURE_LETSENCRYPT" == false && "$ASSUME_SSL" == false ) ]]; then
    output "Starting nginx early so the panel port responds during installation..."
    configure_nginx || warning "Early nginx start failed; final nginx setup will retry automatically."
  fi
  panel_composer_deps
  create_db_user "$MYSQL_USER" "$MYSQL_PASSWORD"
  create_database "$MYSQL_DB" "$MYSQL_USER"
  configure_panel
  ensure_splash_video
  "$PHP_BIN" artisan optimize:clear || true
  "$PHP_BIN" artisan view:clear || true
  panel_permissions
  panel_cron
  panel_queue
  configure_nginx
  [[ "$CONFIGURE_LETSENCRYPT" == true ]] && panel_letsencrypt
  if ! curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1:443/" 2>/dev/null && ! curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1/" 2>/dev/null; then
    warning "Panel health check failed. Repairing nginx/PHP-FPM and retrying..."
    configure_nginx || true
    systemctl restart "$PHP_FPM_SERVICE" nginx || true
    sleep 2
    curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1:443/" 2>/dev/null || curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1/" 2>/dev/null || warning "Panel still not responding locally; check: systemctl status nginx $PHP_FPM_SERVICE --no-pager"
  else
    success "Panel health check passed."
  fi
}


env_value() {
  local key="$1" value
  value="$(grep -E "^${key}=" "$PANEL_DIR/.env" | tail -n1 | cut -d= -f2- || true)"
  value="${value%\"}"; value="${value#\"}"; value="${value%\'}"; value="${value#\'}"
  printf '%s' "$value"
}

panel_reinstall() {
  warning "Fresh reinstall will delete the existing Barztyl database, admin account, panel files, queue service, cron job and nginx site."
  printf '* Type REINSTALL to continue: '
  local confirm; read -r confirm
  [[ "$confirm" == "REINSTALL" ]] || { error "Reinstall aborted."; exit 1; }
  local old_db old_user backup
  old_db="$(env_value DB_DATABASE)"; old_user="$(env_value DB_USERNAME)"
  backup="/root/barztyl-env-backup-$(date +%Y%m%d-%H%M%S)"
  cp "$PANEL_DIR/.env" "$backup" || true
  output "Old .env backed up to $backup"
  disable_service barztyl-queue || true
  rm -f /etc/systemd/system/barztyl-queue.service
  systemctl daemon-reload || true
  if check_db_connection; then
    [[ -n "$old_db" ]] && mariadb_cmd -u root -e "DROP DATABASE IF EXISTS \`$old_db\`;" || true
    [[ -n "$old_user" ]] && mariadb_cmd -u root -e "DROP USER IF EXISTS '$old_user'@'127.0.0.1'; FLUSH PRIVILEGES;" || true
  else
    warning "Could not connect to MariaDB as root; database reset skipped. Fresh install will reuse/reset credentials during setup."
  fi
  { crontab -l 2>/dev/null | grep -vF "$PANEL_DIR/artisan schedule:run" || true; } | crontab - || true
  rm -rf "$PANEL_DIR"
  rm -f /etc/nginx/sites-enabled/barztyl.conf /etc/nginx/sites-available/barztyl.conf /etc/nginx/conf.d/barztyl.conf
  nginx -t && systemctl restart nginx || true
  success "Old panel removed. Starting fresh installation; enter new credentials."
  panel_ui
}

panel_resume_ui() {
  welcome panel
  check_arch_panel
  MYSQL_DB="$(env_value DB_DATABASE)"; MYSQL_DB="${MYSQL_DB:-panel}"
  MYSQL_USER="$(env_value DB_USERNAME)"; MYSQL_USER="${MYSQL_USER:-pterodactyl}"
  MYSQL_PASSWORD="$(env_value DB_PASSWORD)"
  TIMEZONE="$(env_value APP_TIMEZONE)"; TIMEZONE="${TIMEZONE:-Europe/Stockholm}"
  EMAIL="$(env_value APP_SERVICE_AUTHOR)"
  local app_url; app_url="$(env_value APP_URL)"
  FQDN="${app_url#http://}"; FQDN="${FQDN#https://}"; FQDN="${FQDN%%/*}"
  TELEMETRY="$(env_value PTERODACTYL_TELEMETRY_ENABLED)"; TELEMETRY="${TELEMETRY:-true}"

  output "Resuming Barztyl installation in $PANEL_DIR"
  output "Updating Barztyl files..."
  git config --global --add safe.directory "$PANEL_DIR" || true
  local before_sha after_sha
  before_sha="$(git -C "$PANEL_DIR" rev-parse HEAD 2>/dev/null || true)"
  git -C "$PANEL_DIR" pull --ff-only || { warning "Git pull failed. Fetching and resetting panel files to origin/$BRANCH..."; git -C "$PANEL_DIR" fetch origin "$BRANCH" && git -C "$PANEL_DIR" reset --hard "origin/$BRANCH"; }
  after_sha="$(git -C "$PANEL_DIR" rev-parse HEAD 2>/dev/null || true)"
  PANEL_UPDATED=false
  [[ "$before_sha" != "$after_sha" ]] && PANEL_UPDATED=true
  cd "$PANEL_DIR"

  if [[ -z "$EMAIL" ]] || ! valid_email "$EMAIL"; then
    email_input EMAIL "Provide the email address that will be used to configure Let's Encrypt and Barztyl: " "Email cannot be empty or invalid"
  fi
  while true; do
    printf '* Set the FQDN of this panel [%s]: ' "$FQDN"
    local fqdn_input; read -r fqdn_input
    [[ -n "$fqdn_input" ]] && FQDN="$fqdn_input"
    valid_hostname "$FQDN" && break
  done
  FQDN="${FQDN%.}"
  if [[ "$FQDN" == *:* && "$FQDN" != '['*']' ]]; then FQDN="[$FQDN]"; fi

  local user_count="0"
  user_count="$("$PHP_BIN" artisan tinker --execute='echo \Pterodactyl\Models\User::count();' 2>/dev/null | tail -n1 || echo 0)"
  if [[ "$user_count" == "0" ]]; then
    email_input USER_EMAIL "Email address for the initial admin account [$EMAIL]: " "Email cannot be empty or invalid" "$EMAIL"
    while true; do required_input USER_USERNAME "Username for the initial admin account: " "Username cannot be empty"; valid_username "$USER_USERNAME" && break; done
    while true; do required_input USER_FIRSTNAME "First name for the initial admin account: " "Name cannot be empty"; valid_name "$USER_FIRSTNAME" && break; done
    while true; do required_input USER_LASTNAME "Last name for the initial admin account: " "Name cannot be empty"; valid_name "$USER_LASTNAME" && break; done
    while true; do password_input USER_PASSWORD "Password for the initial admin account: " "Password cannot be empty"; valid_admin_password "$USER_PASSWORD" && break; done
  else
    USER_EMAIL="$EMAIL"; USER_USERNAME="(existing)"; USER_FIRSTNAME="(existing)"; USER_LASTNAME="(existing)"; USER_PASSWORD=""
  fi

  if [[ "$USER_MODE" == true || "$HAS_SYSTEMD" == false || "$FQDN" == *.boxd.sh || "$(hostname -f 2>/dev/null || hostname)" == *boxd* ]]; then
    CONFIGURE_FIREWALL=false
    CONFIGURE_LETSENCRYPT=false
    ASSUME_SSL=false
    output "Detected boxd.sh proxy: HTTPS is terminated by boxd and forwarded as plain HTTP to port 443."
  else
    ask_firewall CONFIGURE_FIREWALL
    if ! is_ip "$FQDN" && [[ "$FQDN" != "localhost" ]]; then
      ask_letsencrypt
      [[ "$CONFIGURE_LETSENCRYPT" == false ]] && ask_assume_ssl
    else
      warning "* Let's Encrypt will not be available for IP addresses."
    fi
    if [[ "$CONFIGURE_LETSENCRYPT" == true || "$ASSUME_SSL" == true ]]; then
      verify_fqdn "$FQDN" || { error "Installation aborted."; exit 1; }
    fi
  fi
  panel_summary
  printf '\n* Resume configuration completed. Continue with installation? (Y/n): '
  local confirm; read -r confirm
  if [[ -z "$confirm" ]] || is_yes "$confirm"; then
    panel_resume_install "$user_count"
    PANEL_INSTALLED_IN_SESSION=true
    panel_goodbye
  else
    error "Installation aborted."
    exit 1
  fi
}
panel_resume_install() {
  if [[ "$USER_MODE" == true ]]; then user_panel_install; return; fi
  local user_count="$1"
  output "Resuming installation.. this might take a while!"
  if ! command -v nginx >/dev/null 2>&1 || ! command -v "$PHP_BIN" >/dev/null 2>&1 || ! command -v mariadb >/dev/null 2>&1 && ! command -v mysql >/dev/null 2>&1 || ! command -v node >/dev/null 2>&1; then
    panel_dependencies
  else
    output "Dependencies already installed, skipping package installation."
    systemctl enable --now "$CACHE_SERVICE" nginx mariadb cron 2>/dev/null || systemctl enable --now "$CACHE_SERVICE" nginx mariadb crond 2>/dev/null || true
    if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then systemctl enable --now "php${PHP_VERSION}-fpm" || true; else systemctl enable --now php-fpm || true; fi
  fi
  if ! check_db_connection; then
    if [[ "$HAS_SYSTEMD" == false ]]; then
      warning "MariaDB root access unavailable in this container. Falling back to SQLite container panel mode."
      USER_MODE=true
      container_fallback_port
      [[ "$USER_USERNAME" == "(existing)" ]] && USER_USERNAME="barz"
      [[ "$USER_FIRSTNAME" == "(existing)" ]] && USER_FIRSTNAME="barz"
      [[ "$USER_LASTNAME" == "(existing)" ]] && USER_LASTNAME="dev"
      user_panel_install
      return
    fi
    exit 1
  fi
  cd "$PANEL_DIR"
  output "Rebuilding panel frontend to apply the latest UI..."
  panel_composer_deps
  create_db_user "$MYSQL_USER" "$MYSQL_PASSWORD"
  create_database "$MYSQL_DB" "$MYSQL_USER"
  local app_url="http://$FQDN"
  [[ "$ASSUME_SSL" == true || "$CONFIGURE_LETSENCRYPT" == true || "$FQDN" == *.boxd.sh ]] && app_url="https://$FQDN"
  sed -i "s@^APP_URL=.*@APP_URL=$app_url@" .env
  "$PHP_BIN" artisan migrate --seed --force
  if [[ "$user_count" == "0" ]]; then
    "$PHP_BIN" artisan p:user:make \
      --email="$USER_EMAIL" --username="$USER_USERNAME" \
      --name-first="$USER_FIRSTNAME" --name-last="$USER_LASTNAME" \
      --password="$USER_PASSWORD" --admin=1
  fi
  ensure_splash_video
  panel_permissions
  panel_cron
  panel_queue
  configure_nginx
  [[ "$CONFIGURE_LETSENCRYPT" == true ]] && panel_letsencrypt
  output "Restarting panel services automatically..."
  systemctl restart "php${PHP_VERSION}-fpm" nginx barztyl-queue 2>/dev/null || systemctl restart php-fpm nginx barztyl-queue || true
  sleep 2
  if curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1:443/"; then
    success "Panel health check passed on port 443."
  else
    warning "Port 443 not responding. Repairing nginx config automatically..."
    configure_nginx || true
    systemctl restart "php${PHP_VERSION}-fpm" nginx barztyl-queue 2>/dev/null || systemctl restart php-fpm nginx barztyl-queue || true
    sleep 2
    curl -fsS -o /dev/null --max-time 10 -H "Host: $FQDN" "http://127.0.0.1:443/" && success "Panel repaired and responding on port 443." || warning "Panel still not responding on 443; check systemctl status nginx --no-pager"
  fi
  if [[ -x /usr/local/bin/wings && -f /etc/systemd/system/wings.service ]]; then
    auto_configure_wings
  fi
}

# ---------------- Wings UI ----------------

auto_configure_wings() {
  if [[ ! -f "$PANEL_DIR/.env" || ! -f "$PANEL_DIR/artisan" ]]; then
    warning "Panel not found on this machine; skipping automatic Location/Node/Wings configuration."
    return 0
  fi
  local fqdn="${FQDN:-${WINGS_FQDN:-}}"
  if [[ -z "$fqdn" ]]; then
    local app_url; app_url="$(env_value APP_URL)"
    fqdn="${app_url#http://}"; fqdn="${fqdn#https://}"; fqdn="${fqdn%%/*}"; fqdn="${fqdn%%:*}"
  fi
  [[ -n "$fqdn" ]] || { warning "Panel FQDN not found; skipping automatic node setup."; return 0; }
  local scheme="http" behind_proxy="--behind-proxy"
  if [[ "$CONFIGURE_LETSENCRYPT" == true && "$fqdn" != *.boxd.sh ]]; then
    scheme="https"; behind_proxy=""
  fi
  output "Auto-configuring Location + Node 'barz tampan' (panel domain $fqdn, Wings via 127.0.0.1) ..."
  mkdir -p /etc/pterodactyl /var/lib/pterodactyl/volumes /var/run/wings
  (cd "$PANEL_DIR" && "$PHP_BIN" artisan barztyl:auto-node --fqdn="127.0.0.1" --allocation-ip="$fqdn" --scheme=http --behind-proxy --write-config=/etc/pterodactyl/config.yml)
  systemctl daemon-reload
  systemctl enable docker wings
  systemctl restart docker
  systemctl restart wings
  sleep 3
  if curl -sS -o /dev/null --max-time 5 "http://127.0.0.1:8080/api/system" 2>/dev/null || systemctl is-active --quiet wings; then
    success "Wings auto-configured and restarted. Location/Node: barz tampan, allocations $fqdn (alias barz) 25565-25800."
  else
    warning "Wings service restarted but local API check failed. Inspect: journalctl -u wings -n 80 --no-pager"
    systemctl status wings --no-pager || true
  fi

}

ask_dbhost() {
  printf '* Do you want to automatically configure a user for database hosts? (y/N): '
  local answer; read -r answer
  if is_yes "$answer"; then
    CONFIGURE_DBHOST=true
    printf '* Do you want to configure MySQL to be accessed externally? (y/N): '
    read -r answer
    if is_yes "$answer"; then
      while true; do
        printf '* Enter the panel address (blank for any address): '
        read -r MYSQL_DBHOST_HOST
        [[ -z "$MYSQL_DBHOST_HOST" ]] && { MYSQL_DBHOST_HOST="%"; break; }
        valid_hostname "$MYSQL_DBHOST_HOST" && break
      done
      MYSQL_DBHOST_HOST="${MYSQL_DBHOST_HOST#[}"; MYSQL_DBHOST_HOST="${MYSQL_DBHOST_HOST%]}"
      if [[ "$CONFIGURE_FIREWALL" == true ]]; then
        warning "Allow incoming traffic to port 3306 (MySQL) can potentially be a security risk, unless you know what you are doing!"
        printf '* Would you like to allow incoming traffic to port 3306? (y/N): '
        read -r answer
        is_yes "$answer" && CONFIGURE_DB_FIREWALL=true
      fi
    fi
  fi
}
wings_goodbye() {
  echo; brake 70
  output "Wings installation completed"
  output ""
  output "Location, Node, allocations and Wings config were auto-configured when the panel is on this machine."
  output "Please refer to the official guide, $(hyperlink "https://docs.pterodactyl.io/v2/wings/installing#configuring-wings")"
  output ""
  output "You can either copy the configuration file from the panel manually to /etc/pterodactyl/config.yml"
  output "or, you can use the \"auto deploy\" button from the panel and simply paste the command in this terminal"
  output ""
  output "You can then start Wings manually to verify that it's working"
  output ""
  output "sudo wings"
  output ""
  output "Once you have verified that it is working, use CTRL+C and then start Wings as a service (runs in the background)"
  output ""
  output "systemctl start wings"
  output ""
  echo -e "* ${COLOR_RED}Note${COLOR_NC}: It is recommended to enable swap (for Docker, read more about it in official documentation)."
  if [[ "$CONFIGURE_FIREWALL" == false ]]; then
    echo -e "* ${COLOR_RED}Note${COLOR_NC}: If you haven't configured your firewall, ports 8080 and 2022 needs to be open."
  fi
  brake 70; echo
}
wings_ui() {
  if [[ -x /usr/local/bin/wings && -f /etc/systemd/system/wings.service ]] && command -v docker >/dev/null 2>&1; then
    success "Wings is already installed. Repairing service state instead of reinstalling."
    systemctl daemon-reload
    systemctl enable docker wings
    systemctl start docker
    auto_configure_wings
    return 0
  fi
  welcome wings
  check_virt
  echo "* "
  echo "* The installer will install Docker, required dependencies for Wings"
  echo "* as well as Wings itself. But it's still required to create the node"
  echo "* on the panel and then place the configuration file on the node manually after"
  echo "* the installation has finished. Read more about this process on the"
  echo "* official documentation: $(hyperlink "https://docs.pterodactyl.io/v2/wings/installing#configuring-wings")"
  echo "* "
  echo -e "* ${COLOR_RED}Note${COLOR_NC}: this script will not start Wings automatically (will install systemd service, not start it)."
  echo -e "* ${COLOR_RED}Note${COLOR_NC}: this script will not enable swap (for docker)."
  brake 42

  if [[ "$PANEL_INSTALLED_IN_SESSION" == true ]]; then
    WINGS_FQDN="$FQDN"; WINGS_EMAIL="$EMAIL"
  else
    ask_firewall CONFIGURE_FIREWALL
  fi

  ask_dbhost
  if [[ "$CONFIGURE_DBHOST" == true ]]; then
    if command -v mariadb >/dev/null 2>&1 || command -v mysql >/dev/null 2>&1; then
      INSTALL_MARIADB=false
    else
      INSTALL_MARIADB=true
    fi
    while true; do required_input MYSQL_DBHOST_USER "Database host username (pterodactyluser): " "" "pterodactyluser"; valid_db_id "$MYSQL_DBHOST_USER" && break; done
    password_input MYSQL_DBHOST_PASSWORD "Database host password: " "Password cannot be empty"
  fi

  if [[ "$PANEL_INSTALLED_IN_SESSION" == false ]]; then
    warning "You cannot use Let's Encrypt with your hostname as an IP address! It must be a FQDN (e.g. node.example.org)."
    ask_letsencrypt
  fi

  if [[ "$CONFIGURE_LETSENCRYPT" == true ]]; then
    while [[ -z "$WINGS_FQDN" ]]; do
      printf '* Set the FQDN to use for Let'\''s Encrypt (node.example.com): '
      read -r WINGS_FQDN
      if [[ -z "$WINGS_FQDN" ]]; then error "FQDN cannot be empty"; continue; fi
      valid_hostname "$WINGS_FQDN" || { WINGS_FQDN=""; continue; }
      if is_ip "$WINGS_FQDN" || [[ "$WINGS_FQDN" == "localhost" ]]; then
        error "Let's Encrypt requires a public hostname, not an IP address or localhost."
        WINGS_FQDN=""; continue
      fi
      WINGS_FQDN="${WINGS_FQDN%.}"
      if ! verify_fqdn "$WINGS_FQDN"; then
        printf '* Do you still want to automatically configure HTTPS using Let'\''s Encrypt? (y/N): '
        local answer; read -r answer
        if is_yes "$answer"; then WINGS_FQDN=""; else CONFIGURE_LETSENCRYPT=false; WINGS_FQDN=""; fi
      fi
    done
    if ! valid_email "$WINGS_EMAIL"; then
      email_input WINGS_EMAIL "Enter email address for Let's Encrypt: " "Email cannot be empty or invalid"
    fi
  fi

  printf '* Proceed with installation? (y/N): '
  local confirm; read -r confirm
  if is_yes "$confirm"; then
    wings_install
    wings_goodbye
  else
    error "Installation aborted."
    exit 1
  fi
}

# ---------------- Wings installer ----------------
wings_dependencies() {
  output "Installing dependencies for $OS $OS_VER..."
  if [[ "$CONFIGURE_FIREWALL" == true ]]; then
    install_firewall
    output "Opening port 22 (SSH), 8080 (Wings Port), 2022 (Wings SFTP Port)"
    [[ "$CONFIGURE_LETSENCRYPT" == true ]] && firewall_allow 80 443
    [[ "$CONFIGURE_DB_FIREWALL" == true ]] && firewall_allow 3306
    firewall_allow 22; output "Allowed port 22"
    firewall_allow 8080; output "Allowed port 8080"
    firewall_allow 2022; [[ "$CONFIGURE_FIREWALL" == true ]] && output "Allowed port 2022"
    [[ "$CONFIGURE_FIREWALL" == true ]] && success "Firewall ports opened!"
  fi

  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    # Remove distro Docker packages that conflict with Docker CE
    # (for example docker-compose-v2 vs docker-compose-plugin).
    local conflict_packages=()
    local pkg
    for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
      if dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
        conflict_packages+=("$pkg")
      fi
    done
    if [[ ${#conflict_packages[@]} -gt 0 ]]; then
      output "Removing conflicting Docker packages: ${conflict_packages[*]}"
      apt-get remove -y "${conflict_packages[@]}" || true
      apt-get install -f -y || true
    fi
    update_repos
    install_packages ca-certificates gnupg lsb-release
    mkdir -p /etc/apt/keyrings
    curl -fsSL "https://download.docker.com/linux/$OS/gpg" | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/$OS $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list
  else
    install_packages dnf-plugins-core
    if rpm -q podman >/dev/null 2>&1 || rpm -q runc >/dev/null 2>&1; then dnf remove -y podman runc; fi
    if [[ "$OS_VER_MAJOR" == "10" ]]; then
      dnf config-manager --add-repo=https://download.docker.com/linux/rhel/docker-ce.repo
    else
      dnf config-manager --add-repo=https://download.docker.com/linux/centos/docker-ce.repo
    fi
    [[ "$CONFIGURE_LETSENCRYPT" == true ]] && install_packages epel-release
    install_packages device-mapper-persistent-data lvm2
    if [[ "$OS_VER_MAJOR" == "10" ]] && ! modinfo xt_addrtype >/dev/null 2>&1; then
      install_packages "kernel-modules-extra-$(uname -r)"
    fi
  fi
  update_repos
  if ! install_packages docker-ce docker-ce-cli containerd.io; then
    warning "Docker CE installation failed. Falling back to distro Docker packages..."
    if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
      apt-get install -f -y || true
      install_packages docker.io containerd runc
    else
      install_packages docker containerd runc || install_packages podman
    fi
  fi
  [[ "$INSTALL_MARIADB" == true ]] && install_packages mariadb-server
  [[ "$CONFIGURE_LETSENCRYPT" == true ]] && install_packages certbot
  systemctl enable --now docker
  [[ "$INSTALL_MARIADB" == true ]] && systemctl enable --now mariadb
  success "Dependencies installed!"
}
download_wings() {
  latest_wings_version
  echo "* Downloading Pterodactyl Wings.. "
  mkdir -p /etc/pterodactyl
  if [[ "$WINGS_VERSION" == "latest" ]]; then
    curl -fL -o /usr/local/bin/wings "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_${ARCH}"
  else
    curl -fL -o /usr/local/bin/wings "https://github.com/pterodactyl/wings/releases/download/${WINGS_VERSION}/wings_linux_${ARCH}"
  fi
  chmod u+x /usr/local/bin/wings
  success "Pterodactyl Wings downloaded successfully"
}
wings_service() {
  output "Installing systemd service.."
  cat > /etc/systemd/system/wings.service <<'EOF'
[Unit]
Description=Pterodactyl Wings Daemon
After=docker.service
Requires=docker.service
PartOf=docker.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
PIDFile=/var/run/wings/daemon.pid
ExecStart=/usr/local/bin/wings
Restart=on-failure
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable wings
  success "Installed systemd service!"
}
wings_letsencrypt() {
  local failed=false
  output "Configuring LetsEncrypt.."
  if [[ -f "/etc/letsencrypt/live/$WINGS_FQDN/fullchain.pem" && -f "/etc/letsencrypt/live/$WINGS_FQDN/privkey.pem" ]]; then
    success "Using existing Let's Encrypt certificate."
    return 0
  fi
  systemctl stop nginx 2>/dev/null || true
  certbot certonly --no-eff-email --email "$WINGS_EMAIL" --standalone -d "$WINGS_FQDN" || failed=true
  systemctl start nginx 2>/dev/null || true
  if [[ ! -d "/etc/letsencrypt/live/$WINGS_FQDN/" || "$failed" == true ]]; then
    warning "The process of obtaining a Let's Encrypt certificate failed!"
  else
    success "The process of obtaining a Let's Encrypt certificate succeeded!"
  fi
}
configure_dbhost() {
  output "Configuring MySQL.."
  valid_db_id "$MYSQL_DBHOST_USER"
  check_db_connection
  create_db_user "$MYSQL_DBHOST_USER" "$MYSQL_DBHOST_PASSWORD" "$MYSQL_DBHOST_HOST"
  grant_privileges "*" "$MYSQL_DBHOST_USER" "$MYSQL_DBHOST_HOST"
  if [[ "$MYSQL_DBHOST_HOST" != "127.0.0.1" ]]; then
    echo "* Changing MySQL bind address.."
    if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
      sed -i -E 's/^[#[:space:]]*bind-address[[:space:]]*=.*/bind-address=0.0.0.0/' /etc/mysql/mariadb.conf.d/50-server.cnf
    else
      sed -i -E 's/^[#[:space:]]*bind-address[[:space:]]*=.*/bind-address=0.0.0.0/' /etc/my.cnf.d/mariadb-server.cnf
    fi
    systemctl restart mariadb
  fi
  success "MySQL configured!"
}
wings_install() {
  if [[ "$USER_MODE" == true ]]; then warning "Wings/Docker need root or a privileged container. Skipping Wings in container user mode; panel-only mode is ready."; return 0; fi
  output "Installing pterodactyl wings.."
  wings_dependencies
  download_wings
  wings_service
  [[ "$CONFIGURE_DBHOST" == true ]] && configure_dbhost
  [[ "$CONFIGURE_LETSENCRYPT" == true ]] && wings_letsencrypt
  auto_configure_wings
}

# ---------------- Uninstall ----------------
RM_PANEL=false; RM_WINGS=false
disable_service() {
  if systemctl cat "$1" >/dev/null 2>&1; then systemctl disable --now "$1" || true; fi
}
uninstall_panel_files() {
  output "Removing panel files..."
  rm -rf "$PANEL_DIR"
  rm -f /var/log/nginx/barztyl.app-access.log* /var/log/nginx/barztyl.app-error.log*
  if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    rm -f /etc/nginx/sites-enabled/barztyl.conf /etc/nginx/sites-available/barztyl.conf
    if [[ ! -e /etc/nginx/sites-enabled/default && -f /etc/nginx/sites-available/default ]]; then
      ln -s /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default
    fi
  else
    rm -f /etc/nginx/conf.d/barztyl.conf /etc/php-fpm.d/www-barztyl.conf
  fi
  systemctl restart nginx || true
  success "Removed panel files."
}
uninstall_wings_files() {
  output "Removing Wings docker containers..."
  if command -v docker >/dev/null 2>&1; then
    local containers container
    containers="$(docker ps -aq --filter label=Service=Pterodactyl || true)"
    for container in $containers; do docker rm -fv "$container"; done
  fi
  success "Removed Wings docker containers. Shared images and named volumes are retained."
  output "Removing wings files..."
  rm -f /etc/systemd/system/wings.service /usr/local/bin/wings /etc/logrotate.d/wings
  rm -rf /etc/pterodactyl /var/lib/pterodactyl /var/log/pterodactyl /run/wings /tmp/pterodactyl
  systemctl daemon-reload
  success "Removed wings files."
}
uninstall_database() {
  output "Removing database..."
  if ! check_db_connection; then warning "Skipping database removal."; return 0; fi
  local databases users selected_db="" selected_user="" input
  databases="$(mariadb_cmd -u root -N -e "SELECT schema_name FROM information_schema.schemata WHERE schema_name NOT IN ('information_schema','performance_schema','mysql','sys');")"
  if [[ -n "$databases" ]]; then
    warning "Be careful! This database will be deleted!"
    if grep -qxF panel <<<"$databases"; then
      printf '* Database called panel has been detected. Is it the Barztyl database? (y/N): '
      read -r input
      is_yes "$input" && selected_db="panel"
    fi
    if [[ -z "$selected_db" ]]; then
      brake 30; while IFS= read -r line; do [[ -n "$line" ]] && output "$line"; done <<<"$databases"; brake 30; echo
      while [[ -z "$selected_db" ]]; do
        printf '* Choose the panel database (to skip don'\''t input anything): '
        read -r input
        [[ -z "$input" ]] && break
        if grep -qxF "$input" <<<"$databases"; then selected_db="$input"; else warning "Invalid database name. Try again."; fi
      done
    fi
    [[ -n "$selected_db" ]] && mariadb_cmd -u root -e "DROP DATABASE \`$selected_db\`;" || true
  else
    warning "No valid databases found."
  fi

  output "Removing database user..."
  users="$(mariadb_cmd -u root -N -e "SELECT user FROM mysql.user WHERE host='127.0.0.1' AND user != 'root';")"
  if [[ -n "$users" ]]; then
    warning "Be careful! This user will be deleted!"
    if grep -qxF pterodactyl <<<"$users"; then
      printf '* User called pterodactyl has been detected. Is it the Barztyl user? (y/N): '
      read -r input
      is_yes "$input" && selected_user="pterodactyl"
    fi
    if [[ -z "$selected_user" ]]; then
      brake 30; while IFS= read -r line; do [[ -n "$line" ]] && output "$line"; done <<<"$users"; brake 30; echo
      while [[ -z "$selected_user" ]]; do
        printf '* Choose the panel user (to skip don'\''t input anything): '
        read -r input
        [[ -z "$input" ]] && break
        if grep -qxF "$input" <<<"$users"; then selected_user="$input"; else warning "Invalid username. Try again."; fi
      done
    fi
    if [[ -n "$selected_user" ]]; then
      valid_db_id "$selected_user" && mariadb_cmd -u root -e "DROP USER '$selected_user'@'127.0.0.1';" || true
    fi
  else
    warning "No valid database users found."
  fi
  mariadb_cmd -u root -e "FLUSH PRIVILEGES;" || true
  success "Removed database and database user (if selected)."
}
uninstall_certificates() {
  local certs cert answer
  certs="$({
    [[ "$RM_PANEL" == true ]] && grep -hEo '/etc/letsencrypt/live/[^/[:space:]]+/' /etc/nginx/sites-available/barztyl.conf /etc/nginx/conf.d/barztyl.conf 2>/dev/null || true
    [[ "$RM_WINGS" == true ]] && grep -Eo '/etc/letsencrypt/live/[^/[:space:]]+/' /etc/pterodactyl/config.yml 2>/dev/null || true
  } | cut -d/ -f5 | sort -u)"
  for cert in $certs; do
    [[ -d "/etc/letsencrypt/live/$cert" ]] || continue
    if grep -rFq "/etc/letsencrypt/live/$cert/" /etc/nginx /etc/pterodactyl 2>/dev/null; then
      output "Keeping shared certificate $cert."
      continue
    fi
    printf '* Remove Let'\''s Encrypt certificate %s? (y/N): ' "$cert"
    read -r answer
    is_yes "$answer" && certbot delete --non-interactive --cert-name "$cert" || true
  done
}
uninstall_ui() {
  welcome ""
  RM_PANEL=false; RM_WINGS=false
  if [[ -d "$PANEL_DIR" ]]; then
    output "Panel installation has been detected."
    printf '* Do you want to remove panel? (y/N): '
    local answer; read -r answer
    is_yes "$answer" && RM_PANEL=true
  fi
  if [[ -d /etc/pterodactyl ]]; then
    output "Wings installation has been detected."
    warning "This will remove all the servers!"
    printf '* Do you want to remove Wings (daemon)? (y/N): '
    local answer; read -r answer
    is_yes "$answer" && RM_WINGS=true
  fi
  if [[ "$RM_PANEL" == false && "$RM_WINGS" == false ]]; then
    error "Nothing to uninstall!"
    exit 1
  fi
  brake 30
  output "Uninstall panel? $RM_PANEL"
  output "Uninstall wings? $RM_WINGS"
  brake 30
  printf '* Continue with uninstallation? (y/N): '
  local confirm; read -r confirm
  is_yes "$confirm" || { error "Uninstallation aborted."; exit 1; }

  # Collect cert names before deleting configs.
  local certs=""
  certs="$({
    [[ "$RM_PANEL" == true ]] && grep -hEo '/etc/letsencrypt/live/[^/[:space:]]+/' /etc/nginx/sites-available/barztyl.conf /etc/nginx/conf.d/barztyl.conf 2>/dev/null || true
    [[ "$RM_WINGS" == true ]] && grep -Eo '/etc/letsencrypt/live/[^/[:space:]]+/' /etc/pterodactyl/config.yml 2>/dev/null || true
  } | cut -d/ -f5 | sort -u)"

  if [[ "$RM_PANEL" == true ]]; then
    output "Removing services..."
    disable_service barztyl-queue
    rm -f /etc/systemd/system/barztyl-queue.service
    disable_service "$CACHE_SERVICE"
    [[ "$OS" == "rocky" || "$OS" == "almalinux" ]] && disable_service php-fpm
    systemctl daemon-reload
    success "Removed services."
    uninstall_panel_files
    output "Removing cron jobs..."
    { crontab -l 2>/dev/null | grep -vF "$PANEL_DIR/artisan schedule:run" || true; } | crontab -
    success "Removed cron jobs."
    uninstall_database
  fi
  if [[ "$RM_WINGS" == true ]]; then
    disable_service wings
    uninstall_wings_files
  fi
  local cert answer
  for cert in $certs; do
    [[ -d "/etc/letsencrypt/live/$cert" ]] || continue
    printf '* Remove Let'\''s Encrypt certificate %s? (y/N): ' "$cert"
    read -r answer
    is_yes "$answer" && certbot delete --non-interactive --cert-name "$cert" || true
  done

  brake 62
  [[ "$RM_PANEL" == true ]] && output "Panel uninstallation completed"
  [[ "$RM_WINGS" == true ]] && output "Wings uninstallation completed"
  output "Thank you for using this script."
  brake 62
}

execute_action() {
  local action="$1"
  case "$action" in
    panel) panel_ui ;;
    wings) wings_ui ;;
    panel_wings)
      panel_ui
      printf '* Installation of panel completed. Do you want to proceed to wings installation? (Y/n): '
      local answer; read -r answer
      if [[ -z "$answer" ]] || is_yes "$answer"; then wings_ui; else error "Installation of wings aborted."; exit 1; fi
      ;;
    uninstall) uninstall_ui ;;
  esac
}

reexec_canary() {
  local mapped="$1" tmp
  tmp="$(mktemp)"
  curl -fsSL "$RAW_BASE/canary/install.sh" -o "$tmp"
  BARZTYL_INSTALLER_CHANNEL=canary BARZTYL_INSTALLER_ACTION="$mapped" bash "$tmp"
  local status=$?
  rm -f "$tmp"
  exit "$status"
}

main() {
  require_root
  detect_os
  exec > >(tee -a "$LOG_PATH") 2>&1
  echo -e "\n\n* barztyl-installer $(date) \n\n" >> "$LOG_PATH"

  if [[ -n "${BARZTYL_INSTALLER_ACTION:-}" ]]; then
    execute_action "$BARZTYL_INSTALLER_ACTION"
    return
  fi

  welcome ""
  while true; do
    local options=(
      "Install the panel"
      "Install Wings"
      "Install both [0] and [1] on the same machine (wings script runs after panel)"
      $'Uninstall panel or wings\n'
      "Install panel with canary version of the script (the versions that lives in master, may be broken!)"
      "Install Wings with canary version of the script (the versions that lives in master, may be broken!)"
      "Install both [4] and [5] on the same machine (wings script runs after panel)"
      "Uninstall panel or wings with canary version of the script (the versions that lives in master, may be broken!)"
    )
    output "What would you like to do?"
    local i
    for i in "${!options[@]}"; do output "[$i] ${options[$i]}"; done
    printf '* Input 0-7: '
    local action; read -r action
    if [[ -z "$action" ]]; then error "Input is required"; continue; fi
    if [[ ! "$action" =~ ^[0-7]$ ]]; then error "Invalid option"; continue; fi

    case "$action" in
      0) execute_action panel ;;
      1) execute_action wings ;;
      2) execute_action panel_wings ;;
      3) execute_action uninstall ;;
      4) [[ "$CHANNEL" == "canary" ]] && execute_action panel || reexec_canary panel ;;
      5) [[ "$CHANNEL" == "canary" ]] && execute_action wings || reexec_canary wings ;;
      6) [[ "$CHANNEL" == "canary" ]] && execute_action panel_wings || reexec_canary panel_wings ;;
      7) [[ "$CHANNEL" == "canary" ]] && execute_action uninstall || reexec_canary uninstall ;;
    esac
    break
  done
}

main "$@"
