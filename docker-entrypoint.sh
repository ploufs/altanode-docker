#!/bin/bash
set -e

mkdir -p /var/lib/tailscale /var/run/tailscale
echo "[tailscale] Starting daemon..."
tailscaled \
    --state=/var/lib/tailscale/tailscaled.state \
    --socket=/var/run/tailscale/tailscaled.sock &

ready_timeout="${TS_DAEMON_READY_TIMEOUT:-60}"
if ! [[ "$ready_timeout" =~ ^[1-9][0-9]*$ ]]; then
    echo "[tailscale] TS_DAEMON_READY_TIMEOUT must be a positive number of seconds" >&2
    exit 1
fi

echo "[tailscale] Waiting up to ${ready_timeout}s for the daemon..."
tailscaled_ready=false
for _ in $(seq 1 "$((ready_timeout * 5))"); do
    if tailscale --socket=/var/run/tailscale/tailscaled.sock status >/dev/null 2>&1; then
        tailscaled_ready=true
        break
    fi
    sleep 0.2
done

if [ "$tailscaled_ready" != "true" ]; then
    echo "[tailscale] Daemon did not become ready within ${ready_timeout}s" >&2
    exit 1
fi

echo "[tailscale] Daemon is ready."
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

exec gosu coder /usr/local/bin/altanode-entrypoint "$@"
