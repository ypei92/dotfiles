#!/bin/bash
set -e

##########################################
# Setup Debian CT template as root       #
##########################################
export DEBIAN_FRONTEND=noninteractive

apt update && apt full-upgrade -y
apt install -y sudo adduser locales openssh-server curl ca-certificates dbus

# Non-interactive UTF-8 locale setup
sed -i 's/^# *\(en_US\.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

# Create user ypei and add to sudo group
if ! id -u ypei >/dev/null 2>&1; then
  adduser ypei
fi
usermod -aG sudo ypei

# Clean up apt, ssh host keys, machine-id, and temp before converting to template
apt autoremove --purge -y && apt clean
rm -f /etc/ssh/ssh_host_*
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -sf /etc/machine-id /var/lib/dbus/machine-id
rm -rf /tmp/* /var/tmp/*
