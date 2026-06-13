# WebWarlock OS

WebWarlock OS is a lightweight amd64 Ubuntu 26.04 LTS "Resolute Raccoon" based live-build project for web application development. It uses XFCE, a dark default theme with `#512888` purple accents, APT plus Flatpak, and a small default developer toolset.

The project intentionally uses the WebWarlock OS name for the derivative while documenting the Ubuntu base. The default image includes Google Chrome and VS Code from their vendor APT repositories, so ISO builds require network access to those repositories.

## Goals

- Ubuntu 26.04 LTS `resolute` base, amd64 only.
- XFCE desktop usable on 4 GB RAM systems.
- ISO target below 3 GB, verified after each build.
- Dark default theme with white text and `#512888` accent styling.
- APT and Flatpak enabled by default.
- Chrome and VS Code installed and kept on vendor update channels.
- Bash, Starship, nvm, uv, and uvx ready for web development.
- No Docker, database servers, or listening services installed by default.
- Firewall and unattended security updates enabled.

## Build Requirements

Run the build on an Ubuntu/Debian host with live-build tooling:

```sh
sudo apt update
sudo apt install --no-install-recommends live-build debootstrap xorriso squashfs-tools isolinux syslinux-common
```

Then build:

```sh
sudo lb clean --purge
sudo lb config
sudo lb build
```

The `auto/build` helper also copies the generated image to:

```text
webwarlock-os-26.04-amd64.iso
```

## Project Layout

- `auto/` contains live-build entry points.
- `config/package-lists/` defines default Ubuntu packages.
- `config/hooks/` contains `*.hook.chroot` scripts that perform chroot setup depending on package availability or third-party networks. This live-build discovers local hooks via `config/hooks/*.chroot`, so they must live directly in `config/hooks/` (not a `normal/` subdirectory).
- `config/includes.chroot/` contains files copied directly into the live system.
- `scripts/` contains host-side validation helpers.

## Default Software Policy

Installed by default:

- XFCE, LightDM, NetworkManager, Bluetooth tools, archive manager, screenshot tool, text editor, PDF viewer, and settings tools.
- Git, curl, wget, build-essential, ca-certificates, gnupg, jq, ripgrep, fd, htop, ncdu, rsync, vim, nano, and OpenSSH client.
- Google Chrome, VS Code, Starship, nvm, uv, and uvx.
- Flatpak with Flathub configured system-wide.

Not installed by default:

- Docker and Docker Compose.
- PostgreSQL, MariaDB/MySQL, Redis, MongoDB, or other database services.
- Node.js or project Python runtimes. Use `nvm` and `uv`.
- SSH server or other listening services.

## Optional Tools

The installed desktop includes these scripts:

- `recommended_tools.sh` for heavier development stacks such as Docker, database clients, and optional database services.
- `helpful_tools.sh` for quality-of-life desktop/dev utilities.

Both scripts prompt before installing, are modular, and avoid enabling background services unless explicitly selected.

## Security Defaults

WebWarlock OS enables UFW with deny-incoming/allow-outgoing defaults and enables unattended security updates. The ISO includes only the SSH client. Proprietary drivers and firmware should be selected through the installer rather than broadly bundled into the ISO.

See `/usr/share/webwarlock/docs/Security-and-Defaults.md` in the live system for user-facing details.

## Validation

After a build, run:

```sh
scripts/validate-tree.sh
scripts/check-iso-size.sh webwarlock-os-26.04-amd64.iso
```

`scripts/validate-tree.sh` only validates the project structure and executable bits. It does not run live-build and will not create an ISO.

Manual validation should cover:

- Fresh VM install with default options.
- Install with full-disk encryption selected in the installer.
- Install without third-party driver selection.
- XFCE boots into the WebWarlock dark theme and can be customized through normal XFCE settings.
- Chrome is the default browser and VS Code launches.
- `bash`, `starship`, `nvm`, `uv`, and `uvx` initialize correctly.
- Docker and database services are absent by default.
- Optional scripts can be re-run without duplicating repository configuration.

## Troubleshooting

If bootstrap fails with a message like:

```text
E: Couldn't download packages: libpam-cap
chroot: failed to run command '/usr/bin/env': No such file or directory
```

clean the failed partial chroot and regenerate configuration:

```sh
sudo lb clean --purge
sudo lb config
sudo lb build
```

The project explicitly adds `libpam-cap` to live-build's bootstrap include list in `auto/config`. This avoids a debootstrap edge case where the package is present in Ubuntu's package index but is not resolved cleanly during live-build's bootstrap package download step.

If the failed package changes, for example:

```text
E: Couldn't download packages: libdevmapper1.02.1
```

that usually means the bootstrap mirror or network path dropped one package fetch. `auto/config` uses HTTPS Ubuntu mirrors, disables live-build caching, and adds APT retries for later package stages. Clean and retry first:

```sh
sudo lb clean --purge
sudo lb config
sudo lb build 2>&1 | tee build.log
```

To try a different Ubuntu mirror, regenerate config with:

```sh
sudo env WEBWARLOCK_UBUNTU_MIRROR=https://us.archive.ubuntu.com/ubuntu/ \
  WEBWARLOCK_UBUNTU_SECURITY_MIRROR=https://security.ubuntu.com/ubuntu/ \
  lb config
```

If tree validation succeeds but no ISO exists, the build has not completed the binary image stage yet. Run the actual build and keep a log:

```sh
sudo lb build 2>&1 | tee build.log
```

The final image should appear as `webwarlock-os-26.04-amd64.iso`. If `lb build` stops early, the last error in `build.log` is the next thing to fix.
