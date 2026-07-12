#!/bin/sh
# Adaptador Hermes de secret_check. Interfaz Hermes: comando en $TOOL_INPUT.
# Misma lógica compartida que el resto de motores (scripts/lib/checks.sh).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
secret_check "${TOOL_INPUT:-}"
exit $?
