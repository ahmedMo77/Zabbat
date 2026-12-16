#!/usr/bin/env bash
# Starts the backend (BE_DLL), runs the given e2e files, stops the backend again.
# usage: BE_DIR=/path/with/appsettings BE_DLL=/path/Zabbat.Presentation.dll ./run.sh admin_data.test.mjs [more.mjs]
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BE_DIR="${BE_DIR:-/tmp/be_snap}"
BE_DLL="${BE_DLL:-$BE_DIR/bin/Release/net8.0/Zabbat.Presentation.dll}"
DOTNET="${DOTNET_ROOT:+$DOTNET_ROOT/dotnet}"
DOTNET="${DOTNET:-dotnet}"
export ASPNETCORE_URLS=http://localhost:5080 ASPNETCORE_ENVIRONMENT=Development
cd "$BE_DIR" && "$DOTNET" "$BE_DLL" > "$BE_DIR/run.log" 2>&1 &
BE_PID=$!
trap 'kill $BE_PID 2>/dev/null' EXIT
for i in $(seq 1 60); do curl -s -m 2 localhost:5080/api/health >/dev/null && break; sleep 1; done
cd "$HERE"
rc=0
for f in "$@"; do echo "== $f"; node "$f" || rc=1; done
exit $rc
