#!/bin/sh
# Adaptador Claude Code de scan_file_secrets. Parsea tool_input.file_path del
# JSON del hook (json, no sed sobre el bruto: un "file_path" citado en el
# CONTENIDO escrito no debe casar) y delega en scripts/lib/checks.sh.
# No bloquea (exit 0).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
. "$ROOT/scripts/lib/checks.sh"
FILE=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)
[ -n "$FILE" ] && scan_file_secrets "$FILE"
exit 0
