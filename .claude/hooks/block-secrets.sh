#!/bin/sh
# Adaptador Claude Code de secret_check. Extrae tool_input.command del JSON del hook
# y evalúa SOLO el comando: el JSON completo incluye cwd, transcript_path y la
# descripción, y matchear sobre el bruto da falsos positivos (la barra del cwd
# convierte cualquier borrado relativo en "peligroso"; una descripción que mencione
# un patrón lo dispara). Mismo criterio que protect-configs: input parseado, no bruto.
# Si python3 falta, fail-open documentado (doctor lo marca CRIT; backstop: git hook + CI).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
CMD=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null)
secret_check "$CMD"
exit $?
