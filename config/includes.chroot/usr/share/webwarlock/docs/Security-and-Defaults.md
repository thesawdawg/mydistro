# WebWarlock OS Security and Default Settings

## Firewall

UFW is enabled by default:

```sh
sudo ufw status verbose
```

Defaults:

- Incoming connections are denied.
- Outgoing connections are allowed.
- No web development ports are opened by default.

Localhost development servers such as Vite, Next.js, Django, Flask, Rails, or similar tools remain usable from the same machine because loopback traffic is local.

A UFW profile named `WebWarlock Local Web Development` is provided for common LAN-accessible development ports, but it is not enabled automatically.

Enable it only when you intentionally want other devices on the network to reach your local dev server:

```sh
sudo ufw allow "WebWarlock Local Web Development"
```

## Updates

Unattended security updates are enabled through APT:

```sh
systemctl status unattended-upgrades
```

Chrome and VS Code are installed from their vendor APT repositories so they receive updates through the normal package manager.

## Services

Installed by default:

- NetworkManager.
- LightDM for graphical login.
- Bluetooth support.
- SSH client.

Not installed by default:

- SSH server.
- Docker daemon.
- Database servers.
- Project-specific app runtimes.

Optional scripts may install services, but they ask before enabling or starting background services.

## Full-Disk Encryption

Use the installer encryption option when installing to disk if you want full-disk encryption. WebWarlock OS does not force encryption automatically because disk layout and recovery requirements vary by user.

## Proprietary Drivers

Select proprietary drivers or firmware through the installer when needed. They are not broadly bundled into the ISO by default.
