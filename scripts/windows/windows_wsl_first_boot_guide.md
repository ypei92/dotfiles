# Windows 11 & WSL Debian First-Boot Setup Guide

Step-by-step runbook for setting up a brand-new Windows 11 machine (plus WSL
Debian) to connect Antigravity IDE directly to `debian-agent` over passwordless
SSH and mirror your unified Linux environment locally.

---

## 1. Native Windows 11 Setup (PowerShell)

### 1.1 Install FiraCode Nerd Font on Windows

Install FiraCode Nerd Font in Windows so Windows Terminal and Antigravity IDE
render prompt/Tmux/`lsd` icons properly over Remote-SSH and WSL:

```powershell
winget install --id DEVCOM.FiraCodeNerdFont -e
```

### 1.2 Generate Windows Homelab SSH Key & `~/.ssh/config`

Run in Windows PowerShell to create a keypair with compliant Windows NTFS ACLs
and configure `debian-agent` (`192.168.50.61`):

```powershell
$sshDir = "$env:USERPROFILE\.ssh"
New-Item -ItemType Directory -Force -Path $sshDir | Out-Null

$hostTag = $env:COMPUTERNAME.ToLower().Replace("-", "_")
$keyFile = "id_ed25519_homelab_${hostTag}"

& "C:\Windows\System32\OpenSSH\ssh-keygen.exe" `
  -t ed25519 -C "ypei@$($env:COMPUTERNAME.ToLower())-native" `
  -f "$sshDir\$keyFile"

@"
Host debian-agent
    HostName 192.168.50.61
    User ypei
    IdentityFile "~/.ssh/$keyFile"

Host 192.168.50.*
    IdentityFile "~/.ssh/$keyFile"
"@ | Set-Content -Encoding Ascii "$sshDir\config"
```

*(Press Enter twice at the `ssh-keygen.exe` passphrase prompt for an empty
passphrase.)*

### 1.3 Authorize Key on `debian-agent` & Connect IDE

Windows does not include `ssh-copy-id`, so pipe the public key over `ssh.exe`
(enter `ypei`'s password once when prompted):

```powershell
Get-Content "$env:USERPROFILE\.ssh\$keyFile.pub" |
  ssh.exe ypei@192.168.50.61 `
  "install -d -m 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

# Verify passwordless login
ssh.exe debian-agent
```

In **Antigravity IDE**, open **Remote-SSH**, select **`debian-agent`** (or
`ypei@debian-agent`), and open `/home/ypei/projects/daily_chats` (or any project
under `/home/ypei/projects/`).

---

## 2. Fresh WSL Debian Setup

### 2.1 Install WSL Debian (Administrator PowerShell)

Run in an **elevated (Run as Administrator)** PowerShell window:

```powershell
wsl --install -d Debian
```

Launch `Debian`, create user `ypei`, and run the remaining steps inside the WSL
terminal.

### 2.2 Bootstrap `yadm` Dotfiles & Dev Stack (WSL)

```bash
[ -f ~/.bashrc ] && mv ~/.bashrc ~/.bashrc_origin
sudo apt update && sudo apt install -y yadm
yadm clone https://github.com/ypei92/dotfiles.git
bash ~/scripts/debian/debian_os_auto_setup.sh
exec bash -l
```

### 2.3 Configure WSL -> `debian-agent` Passwordless SSH

```bash
install -d -m 700 ~/.ssh
KEY_FILE="id_ed25519_homelab_$(hostname | tr '[:upper:]-' '[:lower:]_')_wsl"

ssh-keygen -t ed25519 -C "ypei@$(hostname)" -f "$HOME/.ssh/$KEY_FILE" -N ""

cat << EOF >> ~/.ssh/config
Host debian-agent
    HostName 192.168.50.61
    User ypei
    IdentityFile ~/.ssh/$KEY_FILE

Host 192.168.50.*
    IdentityFile ~/.ssh/$KEY_FILE
EOF
chmod 600 ~/.ssh/config

ssh-copy-id -i "$HOME/.ssh/$KEY_FILE.pub" debian-agent
ssh debian-agent
```

### 2.4 Optional - GitHub SSH Key (if pushing repos from WSL)

```bash
ssh-keygen -t ed25519 -C "ypei@utexas.edu" -f ~/.ssh/id_ed25519_github -N ""

cat << 'EOF' >> ~/.ssh/config

Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_github
EOF

cat ~/.ssh/id_ed25519_github.pub
```

Add the printed `.pub` key to GitHub (`Settings -> SSH and GPG keys`). If you
plan to push dotfile edits directly with `yadm`, switch `yadm`'s remote to SSH:

```bash
yadm remote set-url origin git@github.com:ypei92/dotfiles.git
```
