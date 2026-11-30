# homelab-scripts

Scripts for my homelab, starting with Proxmox VE containers installed in one command, in the style of
[tteck's Proxmox VE Helper Scripts](https://github.com/community-scripts/ProxmoxVE).

## Proxmox VE containers

Run on the Proxmox VE host shell, as root:

| App | Command |
| --- | --- |
| [NPMultra](https://github.com/sudoPierre/NPMultra) | `bash -c "$(curl -fsSL https://raw.githubusercontent.com/sudoPierre/homelab-scripts/main/ct/npmultra.sh)"` |

The script asks whether to use the default settings or to choose them (ID, hostname, CPU, RAM, disk,
bridge, static IP or DHCP, VLAN), creates an unprivileged Debian 12 LXC, installs the app in it and
prints its address. The container has no root password: its console in the Proxmox UI opens
logged in as root. Inside the container, `update` updates the app.

### NPMultra

Nginx Proxy Manager with an MCP server. Defaults: 2 CPU, 2 GiB RAM, 12 GB disk.

- The container runs Docker (`nesting=1,keyctl=1`). NPMultra has no published image, so the
  container builds it from the `main` branch: the first install and each update take a few minutes.
- Open `http://<container IP>:81` to create the first admin account. Ports 80 and 443 serve the
  proxied sites.
- Data lives in `/opt/npmultra/data` and `/opt/npmultra/letsencrypt`, kept across updates. Settings
  (time zone, `MCP_*` variables) are in `/opt/npmultra/docker-compose.yml`.
- The MCP server stays off until it is turned on from the MCP Server page.
- `update` rebuilds from the latest `main`; the running proxy keeps serving until the new image is
  ready. `NPMULTRA_BRANCH=develop update` builds another branch.
- Build log: `/var/log/npmultra-build.log`.

## Layout

| Path | Runs on | Role |
| --- | --- | --- |
| `ct/<app>.sh` | Proxmox host | the command users run: container settings, then the install |
| `install/<app>-install.sh` | inside the container | installs the app |
| `misc/build.func` | Proxmox host | shared: prompts, storage, template, `pct create` |
| `misc/install.func` | inside the container | shared: OS update, console autologin, `update` command |

## Adding an app

1. Copy `ct/npmultra.sh` to `ct/<app>.sh`: set `APP`, the `var_*` defaults and `update_script`.
2. Write `install/<app>-install.sh` (lower-case `APP`, spaces removed): it starts with
   `source /dev/stdin <<<"$FUNCTIONS"` and uses `msg_info` / `msg_ok` and `$STD`.
3. Check with `shellcheck`, test on a Proxmox host, then add a row to the table above.

## License

MIT
