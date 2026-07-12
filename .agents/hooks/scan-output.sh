#!/bin/sh
# Adaptador Hermes de scan_file_secrets. Interfaz Hermes: ruta en $TOOL_INPUT_PATH.
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
[ -n "${TOOL_INPUT_PATH:-}" ] && scan_file_secrets "$TOOL_INPUT_PATH"
exit 0
