#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

PIDFILE=".server.pid"

if [ -f "$PIDFILE" ]; then
    PID=$(cat "$PIDFILE")
    if kill -0 "$PID" 2>/dev/null; then
        echo "Serveur déjà démarré (PID: $PID)"
        exit 0
    fi
    rm -f "$PIDFILE"
fi

nohup ./node_modules/.bin/serve . \
    -l tcp://0.0.0.0:5187 \
    > server.log 2>&1 < /dev/null &

PID=$!
echo "$PID" > "$PIDFILE"

echo "n-eleazar démarré."
echo "PID : $PID"
echo "Adresse : http://192.168.1.22:5187"
