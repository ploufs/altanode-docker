#!/bin/sh
set -e

if [ -n "${MACHINENAME:-}" ] && [ "${1:-}" = "altanode" ] && [ "${2:-}" = "run" ]; then
    command=$1
    shift 2
    exec "$command" run --name "$MACHINENAME" "$@"
fi

exec "$@"
