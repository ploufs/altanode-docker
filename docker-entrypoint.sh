#!/bin/bash
set -e

mkdir -p /var/lib/tailscale /var/run/tailscale
tailscaled \
    --state=/var/lib/tailscale/tailscaled.state \
    --socket=/var/run/tailscale/tailscaled.sock \
    --tun=tun &

tailscaled_ready=false
for _ in $(seq 1 100); do
    if tailscale --socket=/var/run/tailscale/tailscaled.sock status >/dev/null 2>&1; then
        tailscaled_ready=true
        break
    fi
    sleep 0.2
done

if [ "$tailscaled_ready" != "true" ]; then
    echo "tailscaled did not become ready" >&2
    exit 1
fi

if [ -n "${TS_AUTHKEY:-}" ]; then
    tailscale_args=()
    if [ -n "${TS_HOSTNAME:-}" ]; then
        tailscale_args+=("--hostname=${TS_HOSTNAME}")
    fi
    tailscale --socket=/var/run/tailscale/tailscaled.sock up \
        --authkey="${TS_AUTHKEY}" \
        --accept-dns="${TS_ACCEPT_DNS:-true}" \
        "${tailscale_args[@]}"
fi

exec gosu coder "$@"
