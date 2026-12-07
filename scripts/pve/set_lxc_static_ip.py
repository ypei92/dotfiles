#!/usr/bin/env python3
"""Set a Proxmox LXC container's static IPv4 address from its CTID.

Run as root on a Proxmox VE host. Maps CTID -> 192.168.50.<CTID - 90>/24 by
default while preserving existing net0 attributes (hwaddr, bridge, firewall,
VLAN tag, IPv6, etc.).

Usage:
    ./set_lxc_static_ip.py <ctid> [ip[/cidr]]
"""

import ipaddress
import re
import subprocess
import sys

BASE_OCTETS = "192.168"
SUBNET_OCTET = 50
CIDR_BITS = 24
CTID_OFFSET = 90
GATEWAY_OCTET = 1
DEFAULT_BRIDGE = "vmbr0"
PCT_BIN = "/usr/sbin/pct"


def main() -> None:
    """Parse arguments and update LXC net0 static IP configuration."""
    if not 2 <= len(sys.argv) <= 3:
        sys.exit(f"Usage: {sys.argv[0]} <ctid> [ip[/cidr]]")

    ctid = int(sys.argv[1])
    gateway = f"{BASE_OCTETS}.{SUBNET_OCTET}.{GATEWAY_OCTET}"

    if len(sys.argv) == 3:
        raw_ip = sys.argv[2]
        with_cidr = raw_ip if "/" in raw_ip else f"{raw_ip}/{CIDR_BITS}"
    else:
        host_octet = ctid - CTID_OFFSET
        if not 2 <= host_octet <= 254:
            sys.exit(
                f"Error: CTID {ctid} -> host octet {host_octet} "
                "is outside valid range 2..254."
            )
        with_cidr = f"{BASE_OCTETS}.{SUBNET_OCTET}.{host_octet}/{CIDR_BITS}"

    ip_cidr = str(ipaddress.IPv4Interface(with_cidr))

    cfg = subprocess.check_output([PCT_BIN, "config", str(ctid)], text=True)
    match = re.search(r"^net0:\s*(.+)$", cfg, re.MULTILINE)
    if match:
        kept = [
            p
            for p in match.group(1).split(",")
            if not p.startswith(("ip=", "gw="))
        ]
        new_net0 = ",".join([*kept, f"ip={ip_cidr}", f"gw={gateway}"])
    else:
        new_net0 = (
            f"name=eth0,bridge={DEFAULT_BRIDGE},"
            f"ip={ip_cidr},gw={gateway},firewall=1"
        )

    print(f"Updating CT {ctid} net0 -> {ip_cidr} (gw {gateway}) ...")
    subprocess.run([PCT_BIN, "set", str(ctid), "-net0", new_net0], check=True)
    updated = subprocess.check_output([PCT_BIN, "config", str(ctid)], text=True)
    for line in updated.splitlines():
        if line.startswith("net0:"):
            print(line)


if __name__ == "__main__":
    main()
