# Welcome to WebWarlock OS

WebWarlock OS is an Ubuntu 26.04 LTS based XFCE desktop tuned for lightweight web application development.

## Included by Default

- Google Chrome as the default browser.
- VS Code.
- Git, build-essential, curl, wget, jq, ripgrep, fd, htop, ncdu, vim, and nano.
- Bash with Starship prompt initialization.
- nvm for Node.js versions.
- uv and uvx for Python project tooling.
- Flatpak with Flathub configured.

## Runtime Policy

Node.js and Python project runtimes are intentionally not preinstalled. Use:

```sh
nvm install --lts
uv python install
```

Docker and database services are also intentionally optional. Use `recommended_tools.sh` when a project needs them.

## Appearance

The default theme is WebWarlock-Dark with purple accent `#512888`. You can change the theme, icons, wallpaper, and window manager settings from the normal XFCE settings tools.

## Useful Commands

```sh
recommended_tools.sh
helpful_tools.sh
uv --version
uvx --version
nvm --version
code
google-chrome
```
