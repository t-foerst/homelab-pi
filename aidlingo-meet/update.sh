#!/usr/bin/env bash
# Holt das neueste Image und startet AidLingo Meet neu, wenn es sich geändert hat. Läuft jede Minute per systemd-Timer.
set -euo pipefail
cd "$(dirname "$0")"

# Nicht eingerichtet oder bewusst mit "docker compose down" entfernt: nichts tun
running=$(docker inspect -f '{{.Image}}' aidlingo-meet 2>/dev/null) || exit 0

output=$(docker compose pull --quiet 2>&1) || { echo "Image konnte nicht geholt werden: $output"; exit 1; }
latest=$(docker image inspect -f '{{.Id}}' "$(docker compose config --images)")
[ "$running" != "$latest" ] || exit 0

echo "Neues Image, starte neu: $latest"
docker compose up -d
docker image prune -f
