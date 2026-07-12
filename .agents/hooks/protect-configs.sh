#!/bin/sh
# Adaptador Hermes de protect_check. Interfaz Hermes: $TOOL_INPUT_PATH (ruta objetivo).
# Se comprueba SOLO la ruta: pasar $TOOL_INPUT completo (comando/contenido) bloquearía
# docs cuyo CONTENIDO mencione rutas protegidas — el mismo bug que ya se arregló en el
# adaptador de Claude Code. Sin ruta, fail-open documentado (backstop: git hook + CI).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
protect_check "${TOOL_INPUT_PATH:-}"
exit $?
