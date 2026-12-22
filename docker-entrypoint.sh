#!/bin/bash
set -e

if [ "$(id -u)" -eq 0 ]; then
    mkdir -p /var/lib/tailscale /var/run/tailscale
    chown -R coder:coder /var/lib/tailscale /var/run/tailscale
    chmod -R u+rwX,go-rwx /var/lib/tailscale /var/run/tailscale
    exec gosu coder "$0" "$@"
fi

mkdir -p /var/lib/tailscale /var/run/tailscale
echo "[tailscale] Starting daemon..."
tailscaled \
    --tun=userspace-networking \
    --socks5-server=localhost:1055 \
    --state=/var/lib/tailscale/tailscaled.state \
    --socket=/var/run/tailscale/tailscaled.sock &
    sleep 2
    

if [ -n "${TS_AUTHKEY:-}" ]; then
    tailscale_args=()
    if [ -n "${TS_HOSTNAME:-}" ]; then
        tailscale_args+=("--hostname=${TS_HOSTNAME}")
    fi
    echo "[tailscale] Auth key detected; starting authentication (key value hidden)."
    if tailscale --socket=/var/run/tailscale/tailscaled.sock up \
            --authkey="${TS_AUTHKEY}" \
            --accept-dns="${TS_ACCEPT_DNS:-true}" \
            "${tailscale_args[@]}"; then
        echo "[tailscale] Authentication/configuration completed successfully."
    else
        echo "[tailscale] Authentication/configuration failed; see tailscale up output above." >&2
        exit 1
    fi
else
    echo "[tailscale] TS_AUTHKEY is empty; automatic authentication skipped."
    echo "[tailscale] Authenticate manually with: tailscale up"
fi

exec "$@"
