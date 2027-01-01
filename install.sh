#!/usr/bin/env bash
set -Eeuo pipefail

# Barztyl interactive installer
# Inspired by the familiar menu flow of community Pterodactyl installers,
# written specifically for https://github.com/barz-dev/barztyl

REPO_URL="https://github.com/barz-dev/barztyl.git"
PANEL_DIR="/var/www/barztyl"
PHP_VERSION="8.3"
NODE_MAJOR="22"
LOG_FILE="/var/log/barztyl-installer.log"

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  echo "Jalankan sebagai root: sudo -i lalu ulangi command-nya." >&2
  exit 1
fi

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

banner() {
  clear 2>/dev/null || true
  cat <<'EOF'
 ____              _        _
| __ )  __ _ _ __ | |_ ____| |_
|  _ \ / _` | '__|| __|_  /| __|
| |_) | (_| | |   | |_ / / | |_
|____/ \__,_|_|    \__/___| \__|

        BARZTYL INSTALLER
  Panel + Global Chat + Wings
EOF
}

ask() {
  local prompt="$1" default="${2:-}" value
  if [[ -n "$default" ]]; then
    read -r -p "$prompt [$default]: " value
    echo "${value:-$default}"
  else
    read -r -p "$prompt: " value
    echo "$value"
  fi
}

ask_secret() {
  local prompt="$1" value
  read -r -s -p "$prompt: " value
  echo >&2
  echo "$value"
}

confirm() {
  local prompt="$1" default="${2:-y}" answer
  read -r -p "$prompt [${default}]: " answer
  answer="${answer:-$default}"
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

random_password() {
  openssl rand -base64 24 | tr -d '\n' | tr '/+' 'Aa' | cut -c1-24
}

detect_os() {
  if [[ ! -r /etc/os-release ]]; then
    echo "OS tidak terdeteksi. Installer ini untuk Ubuntu/Debian." >&2
    exit 1
  fi
  # shellcheck disable=SC1091
  . /etc/os-release
  OS_ID="${ID:-}"
  OS_VERSION="${VERSION_ID:-}"
  OS_CODENAME="${VERSION_CODENAME:-}"
  case "$OS_ID:$OS_VERSION" in
    ubuntu:22.04|ubuntu:24.04|ubuntu:26.04|debian:12|debian:13) ;;
    *)
      echo "OS belum didukung otomatis: $OS_ID $OS_VERSION" >&2
      echo "Pakai Ubuntu 22.04/24.04/26.04 atau Debian 12/13." >&2
      exit 1
      ;;
  esac
}

install_base() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y ca-certificates curl gnupg lsb-release software-properties-common \
    git unzip tar openssl cron ufw
}

install_php_repo_if_needed() {
  if apt-cache show "php${PHP_VERSION}" >/dev/null 2>&1; then
    return
  fi
  if [[ "$OS_ID" == "ubuntu" ]]; then
    add-apt-repository -y ppa:ondrej/php
  else
    curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor -o /usr/share/keyrings/sury-php.gpg
    echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ ${OS_CODENAME} main" \
      > /etc/apt/sources.list.d/sury-php.list
  fi
  apt-get update
}

install_node() {
  if command -v node >/dev/null 2>&1 && [[ "$(node -v | sed 's/v\([0-9]*\).*/\1/')" -ge 22 ]]; then
    return
  fi
  curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash -
  apt-get install -y nodejs
}

install_composer() {
  if command -v composer >/dev/null 2>&1; then
    return
  fi
  curl -fsSL https://getcomposer.org/installer -o /tmp/composer-setup.php
  php /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer
  rm -f /tmp/composer-setup.php
}

set_env() {
  local key="$1" value="$2" file="$PANEL_DIR/.env"
  value=${value//\\/\\\\}
  value=${value//&/\\&}
  value=${value//|/\\|}
  if grep -q "^${key}=" "$file"; then
    sed -i "s|^${key}=.*|${key}=${value}|" "$file"
  else
    echo "${key}=${value}" >> "$file"
  fi
}

configure_firewall_panel() {
  if confirm "Aktifkan/atur UFW firewall?" y; then
    ufw allow OpenSSH || true
    ufw allow 80/tcp || true
    ufw allow 443/tcp || true
    ufw --force enable || true
  fi
}

configure_firewall_wings() {
  if confirm "Buka port Wings 8080 dan SFTP 2022 di UFW?" y; then
    ufw allow OpenSSH || true
    ufw allow 8080/tcp || true
    ufw allow 2022/tcp || true
    ufw --force enable || true
  fi
}

install_panel() {
  detect_os
  banner
  echo "=== Install Barztyl Panel ==="
  echo

  local domain use_ssl email admin_email admin_username admin_password timezone
  domain="$(ask "Domain panel, contoh panel.domainkamu.com")"
  [[ -n "$domain" ]] || { echo "Domain wajib diisi."; exit 1; }
  domain="${domain#http://}"; domain="${domain#https://}"; domain="${domain%%/*}"

  if confirm "Pakai HTTPS Let's Encrypt? Domain harus sudah pointing ke VPS ini" y; then
    use_ssl=1
    email="$(ask "Email untuk Let's Encrypt")"
  else
    use_ssl=0
    email=""
  fi

  admin_email="$(ask "Email admin/owner")"
  admin_username="$(ask "Username admin/owner" "admin")"
  admin_password="$(ask_secret "Password admin (kosongkan = dibuat otomatis)")"
  if [[ -z "$admin_password" ]]; then
    admin_password="$(random_password)"
  fi
  timezone="$(ask "Timezone" "Asia/Jakarta")"

  if [[ -e "$PANEL_DIR/.env" ]]; then
    echo "Barztyl sepertinya sudah terinstall di $PANEL_DIR."
    echo "Pakai menu [3] Update saja, atau backup lalu hapus folder itu manual."
    exit 1
  fi

  install_base
  install_php_repo_if_needed
  apt-get install -y nginx mariadb-server redis-server \
    "php${PHP_VERSION}" "php${PHP_VERSION}-fpm" "php${PHP_VERSION}-cli" \
    "php${PHP_VERSION}-mysql" "php${PHP_VERSION}-mbstring" "php${PHP_VERSION}-xml" \
    "php${PHP_VERSION}-curl" "php${PHP_VERSION}-zip" "php${PHP_VERSION}-bcmath" \
    "php${PHP_VERSION}-gd" "php${PHP_VERSION}-intl" "php${PHP_VERSION}-redis"
  install_node
  install_composer

  systemctl enable --now mariadb redis-server "php${PHP_VERSION}-fpm" nginx cron

  local db_name="barztyl" db_user="barztyl" db_password
  db_password="$(random_password)"
  mysql -u root <<SQL
CREATE DATABASE IF NOT EXISTS \`${db_name}\`;
CREATE USER IF NOT EXISTS '${db_user}'@'127.0.0.1' IDENTIFIED BY '${db_password}';
ALTER USER '${db_user}'@'127.0.0.1' IDENTIFIED BY '${db_password}';
GRANT ALL PRIVILEGES ON \`${db_name}\`.* TO '${db_user}'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL

  mkdir -p /var/www
  if [[ -d "$PANEL_DIR/.git" ]]; then
    git -C "$PANEL_DIR" pull --ff-only
  else
    git clone "$REPO_URL" "$PANEL_DIR"
  fi
  cd "$PANEL_DIR"
  cp .env.example .env

  local app_url="http://${domain}"
  [[ "$use_ssl" == "1" ]] && app_url="https://${domain}"
  set_env APP_NAME '"Barztyl"'
  set_env APP_ENV production
  set_env APP_DEBUG false
  set_env APP_URL "$app_url"
  set_env APP_TIMEZONE "$timezone"
  set_env DB_CONNECTION mysql
  set_env DB_HOST 127.0.0.1
  set_env DB_PORT 3306
  set_env DB_DATABASE "$db_name"
  set_env DB_USERNAME "$db_user"
  set_env DB_PASSWORD "$db_password"
  set_env CACHE_DRIVER redis
  set_env QUEUE_CONNECTION redis
  set_env SESSION_DRIVER redis
  set_env REDIS_HOST 127.0.0.1
  set_env REDIS_PORT 6379
  set_env MAIL_FROM_NAME '"Barztyl Panel"'

  composer install --no-dev --optimize-autoloader --no-interaction
  npm ci
  npm run build
  php artisan key:generate --force
  php artisan migrate --seed --force
  php artisan p:user:make \
    --email="$admin_email" \
    --username="$admin_username" \
    --name-first="Barztyl" \
    --name-last="Owner" \
    --password="$admin_password" \
    --admin=1
  php artisan config:cache
  php artisan route:cache || true
  php artisan view:cache || true

  chown -R www-data:www-data "$PANEL_DIR"
  chmod -R 775 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache"

  cat > /etc/nginx/sites-available/barztyl <<EOF
server {
    listen 80;
    server_name ${domain};
    root ${PANEL_DIR}/public;
    index index.php;
    charset utf-8;
    client_max_body_size 100m;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php${PHP_VERSION}-fpm.sock;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        include fastcgi_params;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}
EOF
  ln -sfn /etc/nginx/sites-available/barztyl /etc/nginx/sites-enabled/barztyl
  rm -f /etc/nginx/sites-enabled/default
  nginx -t
  systemctl restart nginx "php${PHP_VERSION}-fpm"

  cat > /etc/systemd/system/barztyl-queue.service <<EOF
[Unit]
Description=Barztyl Queue Worker
After=network.target redis-server.service mariadb.service

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php ${PANEL_DIR}/artisan queue:work --queue=high,standard,low,default --sleep=3 --tries=3 --timeout=60

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable --now barztyl-queue

  local cron_line="* * * * * php ${PANEL_DIR}/artisan schedule:run >> /dev/null 2>&1"
  (crontab -l 2>/dev/null | grep -v "${PANEL_DIR}/artisan schedule:run" || true; echo "$cron_line") | crontab -

  configure_firewall_panel

  if [[ "$use_ssl" == "1" ]]; then
    apt-get install -y certbot python3-certbot-nginx
    certbot --nginx -d "$domain" --non-interactive --agree-tos -m "$email" --redirect
    systemctl restart nginx
  fi

  echo
  echo "======================================"
  echo "BARZTYL PANEL BERHASIL TERINSTALL"
  echo "URL       : $app_url"
  echo "Email     : $admin_email"
  echo "Username  : $admin_username"
  echo "Password  : $admin_password"
  echo "Database  : $db_name / $db_user"
  echo "DB Pass   : $db_password"
  echo "Log       : $LOG_FILE"
  echo "======================================"
  echo "Simpan password di atas. Jangan share ke publik."
}

install_wings() {
  detect_os
  banner
  echo "=== Install Wings ==="
  echo "Wings adalah daemon yang menjalankan server/container."
  echo "Setelah ini, buat Location + Node di panel, lalu copy config.yml dari tab Configuration."
  echo
  if ! confirm "Lanjut install Docker + Wings di mesin ini?" y; then
    return
  fi

  install_base
  if ! command -v docker >/dev/null 2>&1; then
    curl -fsSL https://get.docker.com/ | CHANNEL=stable bash
  fi
  systemctl enable --now docker

  local arch
  case "$(uname -m)" in
    x86_64|amd64) arch="amd64" ;;
    aarch64|arm64) arch="arm64" ;;
    *) echo "Arsitektur belum didukung: $(uname -m)"; exit 1 ;;
  esac

  mkdir -p /etc/pterodactyl
  curl -fL -o /usr/local/bin/wings \
    "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_${arch}"
  chmod u+x /usr/local/bin/wings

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
  configure_firewall_wings

  if [[ -f /etc/pterodactyl/config.yml ]]; then
    systemctl restart wings
    echo "Wings direstart karena config.yml sudah ada."
  else
    echo
    echo "Docker + Wings binary selesai, tapi Wings belum start karena config belum ada."
    echo "Langkah berikutnya:"
    echo "1. Login panel sebagai admin"
    echo "2. Buat Location"
    echo "3. Buat Node, isi domain/IP node ini"
    echo "4. Buka tab Configuration, copy config ke /etc/pterodactyl/config.yml"
    echo "   atau jalankan auto-deploy command dari panel"
    echo "5. Jalankan: systemctl start wings"
    echo "6. Tambahkan allocations IP + port server"
  fi
  /usr/local/bin/wings --version || true
}

update_panel() {
  detect_os
  if [[ ! -d "$PANEL_DIR/.git" ]]; then
    echo "Barztyl tidak ditemukan di $PANEL_DIR"
    exit 1
  fi
  cd "$PANEL_DIR"
  echo "Backup .env ke /root/barztyl-env-backup-$(date +%Y%m%d-%H%M%S)"
  cp .env "/root/barztyl-env-backup-$(date +%Y%m%d-%H%M%S)"
  php artisan down || true
  git pull --ff-only
  composer install --no-dev --optimize-autoloader --no-interaction
  npm ci
  npm run build
  php artisan migrate --seed --force
  php artisan config:cache
  php artisan route:cache || true
  php artisan view:cache || true
  chown -R www-data:www-data "$PANEL_DIR"
  chmod -R 775 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache"
  systemctl restart barztyl-queue || true
  php artisan up || true
  echo "Update Barztyl selesai."
}

create_admin() {
  if [[ ! -f "$PANEL_DIR/artisan" ]]; then
    echo "Panel belum terinstall di $PANEL_DIR"
    exit 1
  fi
  cd "$PANEL_DIR"
  php artisan p:user:make
}

uninstall_menu() {
  banner
  echo "=== Uninstall ==="
  echo "[0] Uninstall Barztyl Panel saja"
  echo "[1] Uninstall Wings saja"
  echo "[2] Uninstall Panel + Wings"
  echo "[3] Batal"
  local choice
  choice="$(ask "Pilih" "3")"
  case "$choice" in
    0|2)
      if confirm "Yakin hapus panel di $PANEL_DIR? Database tidak dihapus otomatis" n; then
        systemctl disable --now barztyl-queue 2>/dev/null || true
        rm -f /etc/systemd/system/barztyl-queue.service
        rm -f /etc/nginx/sites-enabled/barztyl /etc/nginx/sites-available/barztyl
        rm -rf "$PANEL_DIR"
        systemctl daemon-reload
        nginx -t && systemctl restart nginx || true
        echo "Panel dihapus. Database barztyl masih ada untuk keamanan."
      fi
      ;;
  esac
  case "$choice" in
    1|2)
      if confirm "Yakin hapus Wings binary/service? Data server Docker tidak dihapus" n; then
        systemctl disable --now wings 2>/dev/null || true
        rm -f /etc/systemd/system/wings.service /usr/local/bin/wings
        systemctl daemon-reload
        echo "Wings dihapus. /etc/pterodactyl dan data Docker masih ada."
      fi
      ;;
  esac
}

main() {
  banner
  cat <<'EOF'

Mau ngapain?

[0] Install Barztyl Panel
[1] Install Wings
[2] Install Panel + Wings di VPS yang sama
[3] Update Barztyl Panel
[4] Buat user/admin baru
[5] Uninstall Panel/Wings
[6] Keluar

EOF
  local choice
  choice="$(ask "Input 0-6" "2")"
  case "$choice" in
    0) install_panel ;;
    1) install_wings ;;
    2) install_panel; install_wings ;;
    3) update_panel ;;
    4) create_admin ;;
    5) uninstall_menu ;;
    6) echo "Bye." ;;
    *) echo "Pilihan tidak valid."; exit 1 ;;
  esac
}

main "$@"
