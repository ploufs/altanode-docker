#!/bin/bash
set -e

mkdir -p /var/lib/tailscale /var/run/tailscale
tailscaled \
    --state=/var/lib/tailscale/tailscaled.state \
    --socket=/var/run/tailscale/tailscaled.sock &

ready_timeout="${TS_DAEMON_READY_TIMEOUT:-60}"
if ! [[ "$ready_timeout" =~ ^[1-9][0-9]*$ ]]; then
    echo "TS_DAEMON_READY_TIMEOUT must be a positive number of seconds" >&2
    exit 1
fi

tailscaled_ready=false
for _ in $(seq 1 "$((ready_timeout * 5))"); do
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
