#!/bin/sh
# Adaptador Claude Code de protect_check. Bloquea Edit/Write sobre ficheros de
# framework. Comprueba SOLO tool_input.file_path (no el JSON bruto del hook:
# un doc cuyo CONTENIDO mencione una ruta protegida no debe quedar bloqueado).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
FILE=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)
protect_check "$FILE"
exit $?
