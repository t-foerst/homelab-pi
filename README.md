# homelab-pi

Docker-Compose-Setups für einen Raspberry Pi im Homelab.

## Services

| Ordner | Dienst | Zweck |
|---|---|---|
| `traefik/` | Traefik | Reverse Proxy mit HTTPS für alle Weboberflächen |
| `adguard/` | AdGuard Home | DNS-Server & Werbeblocker |
| `aidlingo-meet/` | [AidLingo Meet](https://github.com/kaiolefoerst-collab/aidlingo-meet) | Online-Meetings mit Live-Übersetzung |
| `monitoring/` | Prometheus, Grafana, node-exporter, pve-exporter | Metriken & Dashboards (u.a. Proxmox) |
| `netbird/` | Netbird | WireGuard-basiertes VPN |
| `uptime-kuma/` | Uptime Kuma | Verfügbarkeits-Monitoring |

## Nutzung

In den jeweiligen Ordner wechseln und starten:

```sh
cd <service>
docker compose up -d
```

`traefik/` zuerst starten, es legt das gemeinsame Docker-Netz `proxy` an.
`traefik/`, `monitoring/` und `aidlingo-meet/` benötigen eine `.env` (siehe jeweils `.env.example`).

## Weboberflächen

| Adresse | Dienst |
|---|---|
| https://meet.foerst.haus | AidLingo Meet |
| https://grafana.foerst.haus | Grafana |
| https://prometheus.foerst.haus | Prometheus (ohne Anmeldung) |
| https://uptime.foerst.haus | Uptime Kuma |
| https://adguard.foerst.haus | AdGuard Home |
| https://ha.foerst.haus | Home Assistant (eigene VM, nicht auf dem Pi) |

- **DNS:** Jeder Name braucht auf dem Router einen statischen Eintrag auf die IP des Pi.
- **Zertifikate:** Let's Encrypt über Cloudflare (DNS-01), von außen muss nichts erreichbar sein.
- **Neuer Dienst:** Container ins Netz `proxy` hängen, Route in `traefik/dynamic/routes.yml` ergänzen, DNS-Eintrag anlegen.
- **Home Assistant** nimmt Anfragen über Traefik nur an, wenn dort unter *Einstellungen → System → Netzwerk → HTTP-Server* `X-Forwarded-For` vertraut wird und `10.10.10.6` als vertrauenswürdiger Proxy eingetragen ist (vor HA 2026.8: `http:` in der `configuration.yaml`). Direkt bleibt es unter `http://ha.home.arpa:8123` erreichbar.
- Die Oberflächen auf dem Pi haben keine eigenen Ports auf dem Pi mehr. AdGuard neu einrichten: für den Assistenten vorübergehend `3000:3000` freigeben und als Port der Oberfläche 80 wählen.

## AidLingo Meet

Läuft derzeit im **Testbetrieb**: `AIDLINGO_MODE=test` (jeder im LAN/VPN kann sich als Trainer anmelden) mit echter Übersetzung über Gemini (`AIDLINGO_AI_PROVIDER=gemini`, Schlüssel in `.env`). Für den echten Betrieb in `aidlingo-meet/docker-compose.yml` `AIDLINGO_MODE=release` setzen. Ohne Schlüssel geht nur die simulierte Übersetzung (`AIDLINGO_AI_PROVIDER=fake`).

Einmalig `docker login ghcr.io` mit einem klassischen GitHub-Token, das nur `read:packages` darf (das Image `ghcr.io/kaiolefoerst-collab/aidlingo-meet` ist privat). Der Pi ist die Staging-Umgebung: Ein systemd-Timer prüft jede Minute auf ein neues Image (`update.sh`) und startet dann sofort neu, auch während eines Meetings.

```sh
sudo cp aidlingo-meet/systemd/aidlingo-meet-update.* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now aidlingo-meet-update.timer
```

- Letzte Updates ansehen: `journalctl -u aidlingo-meet-update`
- Anhalten: `sudo systemctl stop aidlingo-meet-update.timer`
- Alte Version: in `aidlingo-meet/docker-compose.yml` statt `latest` einen Commit-Tag eintragen, z. B. `549807a` (damit pausieren auch die automatischen Updates)
- Einrichtungslinks der Trainer: `docker exec aidlingo-meet python -m app.tools.setup_links`
