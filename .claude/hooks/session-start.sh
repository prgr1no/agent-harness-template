#!/bin/bash
# session-start.sh — SessionStart hook. Inyecta contexto dinámico al arrancar la
# sesión (va a stdout y se añade al contexto). Debe ser rápido (<5s).
# Es "contexto just-in-time" automático: el agente arranca orientado sin releer todo.
# Adaptado de un framework interno previo del equipo (pending-tasks.md -> TASKS.md).

set -euo pipefail

echo "## Contexto de sesión"
echo ""

BRANCH="$(git branch --show-current 2>/dev/null || echo "desconocida")"
echo "- **Rama**: $BRANCH"

# Estado de tickets en TASKS.md (cuenta por veredicto/estado).
if [ -f "TASKS.md" ]; then
  ABIERTOS=$(grep -ciE 'Estado:.*(abierto|en curso|en auditoría|pend-review)' TASKS.md 2>/dev/null || true)
  HECHOS=$(grep -ciE 'Estado:.*completado' TASKS.md 2>/dev/null || true)
  ABIERTOS=${ABIERTOS:-0}; HECHOS=${HECHOS:-0}
  echo "- **Tickets**: $ABIERTOS en curso, $HECHOS completados"
fi

# Peticiones del owner en HUMAN.md.
if [ -f "HUMAN.md" ]; then
  PEND=$(grep -c '^\- \[ \]' HUMAN.md 2>/dev/null || true)
  PEND=${PEND:-0}
  [ "$PEND" -gt 0 ] && echo "- **Peticiones del owner**: $PEND pendientes en HUMAN.md"
fi

# Última entrada del DEVLOG.
if [ -f "DEVLOG.md" ]; then
  LAST=$(grep -m1 '^## [0-9]' DEVLOG.md 2>/dev/null | head -1 | sed 's/## //' | cut -d' ' -f1 || echo "")
  [ -n "$LAST" ] && echo "- **Último DEVLOG**: $LAST"
fi

# Estado de tests.
if [ -d "tests" ] && command -v python3 >/dev/null 2>&1; then
  RES=$(python3 -m pytest tests/ -q --tb=no --no-header 2>/dev/null | tail -1 || true)
  case "$RES" in
    *passed*) echo "- **Tests**: PASS" ;;
    *failed*) echo "- **Tests**: FAIL" ;;
  esac
fi

echo ""
