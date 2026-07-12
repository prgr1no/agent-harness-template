#!/bin/sh
# enforce-lint.sh — PostToolUse(Write|Edit). Pasa Ruff (formato + lint) sobre
# ficheros Python escritos. No bloquea (siempre exit 0); es feedback automático.
# Ruff sustituye a black/isort/flake8 (estándar 2026).
# Interfaz Claude Code: JSON por stdin; se parsea tool_input.file_path con json
# (no sed sobre el bruto: un "file_path" citado en el CONTENIDO no debe casar).

FILE=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)

[ -z "$FILE" ] && exit 0
[ ! -f "$FILE" ] && exit 0
case "$FILE" in *.py) ;; *) exit 0 ;; esac

if command -v ruff >/dev/null 2>&1; then
  ruff format --quiet "$FILE" 2>/dev/null
  ruff check --fix --quiet "$FILE" 2>/dev/null
fi

exit 0
