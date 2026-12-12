#!/usr/bin/env bash
# Выполняется на каждой веб-ВМ от имени yc-user.
set -eu
mkdir -p ~/web
echo "Hello from $(hostname -s)" > ~/web/index.html
echo "OK" > ~/web/health
sudo systemd-run --unit=hw4-web --property=User=yc-user \
  /usr/bin/python3 -m http.server 8080 --directory /home/yc-user/web
sleep 1
curl -fsS http://localhost:8080/
curl -fsS http://localhost:8080/health
