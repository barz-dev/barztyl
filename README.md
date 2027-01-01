<div align="center">

<img src="public/images/barztyl-logo.svg" alt="Barztyl" width="128">

# BARZTYL

### Game server panel, community, and control room in one archive.

![Laravel](https://img.shields.io/badge/Laravel-13-red?style=for-the-badge)
![React](https://img.shields.io/badge/React-19-blue?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-black?style=for-the-badge)

</div>

![Barztyl anime background](public/images/barztyl-anime-background.webp)

Barztyl is a heavily customized fork of **Pterodactyl Panel v2.0.0**, redesigned with the editorial
cream/black/monospace UI language of [barz.web.id](https://barz.web.id), while keeping the usual panel
buttons and server-management workflows.

## Features

- **BARZ UI** — cream `#f4f3ed`, dark `#141414`, sharp borders, uppercase mono labels, archive-style hero.
- **Anime background** — bundled original anime-style background for login, dashboard, and panel pages.
- **Admin appearance control** — background image URL, hero image URL, welcome title/text, announcement,
  accent color, footer text, panel name, logo, and global-chat toggle from Admin Settings.
- **Global Chat** — one room for every logged-in user.
  - Mention users with `@username`.
  - Links are automatically blue and clickable.
  - Owner/Admin crown/shield badges.
  - User avatars.
  - Messages automatically disappear after **12 hours**.
  - Authors and admins can delete messages.
- **Profile photos** — users can upload/change their own avatar by default.
- **Mobile bottom navigation** — Dashboard, Global Chat, Admin, and Account.
- **Modern Pterodactyl v2 base** — Laravel 13, React 19, Vite, TanStack Router/Query, Tailwind 4,
  extension SDK, egg catalog, themes, and the unified admin/client application.
- **Reviactyl-inspired direction** — runtime appearance controls, community features, mobile navigation,
  role badges, announcements, and batteries-included customization without copying Reviactyl code.

## Quick start

### One-command installer (recommended)

On a fresh Ubuntu 22.04/24.04/26.04 or Debian 12/13 VPS, log in as root and run:

```bash
bash <(curl -s https://raw.githubusercontent.com/barz-dev/barztyl/main/install.sh)
```

The interactive menu lets you choose:

```text
[0] Install Barztyl Panel
[1] Install Wings
[2] Install Panel + Wings di VPS yang sama
[3] Update Barztyl Panel
[4] Buat user/admin baru
[5] Uninstall Panel/Wings
[6] Keluar
```

For a single VPS, choose **[2]**, then enter your panel domain, Let's Encrypt email, and admin
email/username/password. The installer sets up PHP 8.3, MariaDB, Redis, Nginx, Node.js 22,
Composer, the Barztyl frontend build, database migrations, queue worker, scheduler, firewall,
optional Let's Encrypt SSL, Docker, and the Wings binary/service.

After Wings is installed, create a Location and Node in the panel, then copy the generated
`/etc/pterodactyl/config.yml` configuration or run the panel's auto-deploy command on the node and
start Wings with `systemctl start wings`.

### Manual installation

Barztyl follows the Pterodactyl Panel v2 installation flow. Use PHP 8.3+, Composer, Node.js 22+,
MySQL/MariaDB, Redis, and a compatible Wings node.

```bash
git clone https://github.com/barz-dev/barztyl.git
cd barztyl
composer install --no-dev --optimize-autoloader
npm ci
npm run build
cp .env.example .env
php artisan key:generate
php artisan migrate --seed --force
```

Then configure your web server, queue worker, scheduler, and Wings. Expired global-chat messages
are hidden immediately after 12 hours and pruned when chat is loaded.

## Admin customization

Open **Admin → Settings → General → Barztyl Appearance** to change:

- Background image URL
- Hero image URL
- Welcome title and text
- Announcement banner
- Accent color
- Footer text
- Global Chat on/off

The panel logo and user-avatar availability remain controlled from the same General settings page.

## Upstream and license

Barztyl is based on [Pterodactyl Panel](https://github.com/pterodactyl/panel) and retains upstream
copyright and MIT license notices. Pterodactyl® is a trademark of its respective owner; Barztyl is an
independent fork and is not affiliated with or endorsed by Pterodactyl.

Code released under the [MIT License](./LICENSE.md).
