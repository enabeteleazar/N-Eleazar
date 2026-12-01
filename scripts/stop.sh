#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

PIDFILE=".server.pid"

if [ ! -f "$PIDFILE" ]; then
    echo "Serveur déjà arrêté."
    exit 0
fi

PID=$(cat "$PIDFILE")

if kill -0 "$PID" 2>/dev/null; then
    kill "$PID"
    echo "Serveur arrêté (PID: $PID)."
else
    echo "Processus introuvable."
fi

rm -f "$PIDFILE"
