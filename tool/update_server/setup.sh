#!/bin/bash
set -euo pipefail
id poultry-updates >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin poultry-updates
mkdir -p /opt/poultry-updates /etc/poultry-updates /var/www/poultry-updates
install -m 755 /tmp/server.py /opt/poultry-updates/server.py
install -m 644 /tmp/update_server.crt /etc/poultry-updates/update_server.crt
install -m 640 -o root -g poultry-updates /tmp/server.key /etc/poultry-updates/server.key
chmod 755 /var/www/poultry-updates
cat > /etc/systemd/system/poultry-updates.service <<'UNIT'
[Unit]
Description=Poultry app update feed (HTTPS, static)
After=network.target

[Service]
User=poultry-updates
Group=poultry-updates
ExecStart=/usr/bin/python3 /opt/poultry-updates/server.py
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now poultry-updates
sleep 1
systemctl is-active poultry-updates
ss -ltnp | grep ':443 '
rm -f /tmp/server.py /tmp/update_server.crt /tmp/server.key /tmp/poultry-updates.conf /tmp/setup_updates.sh
