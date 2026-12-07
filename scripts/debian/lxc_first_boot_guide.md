# Debian LXC First-Boot & Dotfiles Bootstrap Guide

Step-by-step runbook for initializing a new Debian LXC container cloned from the
Proxmox CT template (`debian_ct_template_manual_setup.sh`).

## 1. On Proxmox VE Host (`root`)

Clone the template (skip if already cloned in the Proxmox Web UI):

```bash
pct clone <TEMPLATE_ID> <CTID> --hostname <HOSTNAME> --full
```

Assign the static IPv4 (`192.168.50.<CTID - 90>/24`), start the container, and
regenerate unique SSH host keys:

```bash
python3 ~/scripts/pve/set_lxc_static_ip.py <CTID>
pct start <CTID>
pct exec <CTID> -- bash -c "ssh-keygen -A && \
  (systemctl reset-failed ssh.service ssh.socket || true) && \
  systemctl restart ssh"
```

## 2. From Client Machine (WSL or `debian-agent`)

Homelab SSH keys follow `id_ed25519_homelab_<machine>` (for example,
`id_ed25519_homelab_8086k_win11_wsl` on WSL, or
`id_ed25519_homelab_debian_agent` on `debian-agent`). Push the client's `.pub`
key (`X = CTID - 90`, e.g., CT `151` -> `192.168.50.61`) and connect:

```bash
ssh-copy-id -i ~/.ssh/id_ed25519_homelab_<MACHINE>.pub ypei@192.168.50.<X>
ssh ypei@192.168.50.<X>
```

## 3. Inside the new Debian LXC (`ypei`) - Bootstrap Dotfiles & Dev Tools

Back up the default `.bashrc`, install `yadm`, clone dotfiles, and run the
automated OS/dev setup script:

```bash
[ -f ~/.bashrc ] && mv ~/.bashrc ~/.bashrc_origin
sudo apt update && sudo apt install -y yadm
yadm clone https://github.com/ypei92/dotfiles.git
bash ~/scripts/debian/debian_os_auto_setup.sh
```

Reload the shell (or reconnect via SSH) so prompt, aliases (`mm`), and the
default `py314` Micromamba environment take effect:

```bash
exec bash -l
```

## 4. Optional - Outbound Homelab SSH Key (on `debian-agent`)

If this container will SSH into other homelab servers (`pve-black`, `pve-white`,
`pve-router`, NAS, or LXC/VM guests), generate
`id_ed25519_homelab_debian_agent`, configure `~/.ssh/config`, and copy the key
to target hosts:

```bash
ssh-keygen -t ed25519 -C "ypei@debian-agent" \
  -f ~/.ssh/id_ed25519_homelab_debian_agent -N ""
cat << 'EOF' >> ~/.ssh/config
Host 192.168.50.*
    IdentityFile ~/.ssh/id_ed25519_homelab_debian_agent
EOF
chmod 600 ~/.ssh/config
ssh-copy-id -i ~/.ssh/id_ed25519_homelab_debian_agent.pub \
  root@192.168.50.<TARGET>
```
