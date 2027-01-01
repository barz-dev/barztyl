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

On a fresh Ubuntu 22.04/24.04/26.04, Debian 12/13, Rocky Linux 8/9/10, or AlmaLinux 8/9/10 VPS,
log in as root and run:

```bash
bash <(curl -s https://raw.githubusercontent.com/barz-dev/barztyl/main/install.sh)
```

The menu follows the full community Pterodactyl installer flow:

```text
* What would you like to do?
* [0] Install the panel
* [1] Install Wings
* [2] Install both [0] and [1] on the same machine (wings script runs after panel)
* [3] Uninstall panel or wings

* [4] Install panel with canary version of the script (the versions that lives in master, may be broken!)
* [5] Install Wings with canary version of the script (the versions that lives in master, may be broken!)
* [6] Install both [4] and [5] on the same machine (wings script runs after panel)
* [7] Uninstall panel or wings with canary version of the script (the versions that lives in master, may be broken!)
* Input 0-7:
```

For a single VPS, choose **[2]**. The installer asks for database name/user/password, timezone,
email, initial admin account, panel FQDN, firewall, Let's Encrypt or assumed SSL, and telemetry,
then shows a summary before installing. It sets up PHP 8.3, MariaDB, Redis/Valkey, Nginx,
Node.js 22, Composer, the Barztyl frontend build, database migrations, queue worker, scheduler,
firewall, and optional Let's Encrypt SSL.

The Wings flow asks about firewall, optional database-host user/external MySQL access, and optional
Let's Encrypt, then installs Docker, the latest Wings binary, and the systemd service. After that,
create a Location and Node in the panel, copy the generated `/etc/pterodactyl/config.yml`
configuration or run the panel's auto-deploy command on the node, and start Wings with
`systemctl start wings`.

Stable options install from the `main` branch. Canary options re-run the installer from the
`canary` branch and install Barztyl from that branch.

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
