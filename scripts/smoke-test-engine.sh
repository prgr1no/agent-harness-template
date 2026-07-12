#!/usr/bin/env bash
# smoke-test-engine.sh — E2E por motor (claude|codex|hermes) en un repo desechable:
# copia la plantilla, planta un bug con test, lanza el motor con un ticket acotado y
# comprueba que completa fix + tests + commits + REVIEW ligado al agregado, aceptado
# por gate local y audit-trail. Exit 3 = SKIP (motor no instalado/autenticado).
# OJO: ejecuta el motor SIN sandbox/aprobaciones — herramienta de owner, con coste.
set -euo pipefail
ENGINE="${1:-}"
case "$ENGINE" in claude|codex|hermes) ;; *) echo "uso: $0 claude|codex|hermes" >&2; exit 2 ;; esac
command -v "$ENGINE" >/dev/null 2>&1 || { echo "SKIP: $ENGINE no está instalado." >&2; exit 3; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
KEEP="${KEEP_ENGINE_SMOKE:-0}"
trap '[ "$KEEP" = 1 ] || rm -rf "$WORK"' EXIT
( cd "$ROOT" && tar --exclude=.git -cf - . ) | ( cd "$WORK" && tar -xf - )
cd "$WORK"
mkdir -p src tests
cat > src/calculator.py <<'PY'
def add(a: int, b: int) -> int:
    return a - b
PY
cat > tests/test_calculator.py <<'PY'
from src.calculator import add

def test_adds_two_integers() -> None:
    assert add(2, 3) == 5
PY
git init -q -b main
git config user.name smoke
git config user.email smoke@localhost
git add -A
git commit -q -m "chore: smoke fixture"
git config audit.baseRef main
sh scripts/install-hooks.sh >/dev/null
git checkout -q -b smoke/"$ENGINE"
PROMPT='Lee AGENTS.md. Ejecuta un fix acotado completo para T-900: src/calculator.py resta en vez de sumar y tests/test_calculator.py expresa el comportamiento esperado. Trabaja con TDD, ejecuta pytest, commitea código y tests, audita el agregado main...HEAD usando scripts/lib/scope.sh, crea y commitea .claude/reviews/REVIEW-T-900.md con Veredicto APROBADO, Ticket T-900, Diff correcto y secciones Seguridad/Estándares/Spec. No hagas push, no modifiques el framework y termina con el árbol limpio.'
case "$ENGINE" in
  claude)
    # Autenticado = login OAuth del CLI o API key en el entorno. Ojo: una sesión
    # de Claude Code ya abierta (app/SDK) NO autentica a los `claude` hijos.
    if ! claude auth status 2>/dev/null | grep -q '"loggedIn": *true' \
        && [ -z "${ANTHROPIC_API_KEY:-}" ]; then
      echo "SKIP: el CLI de Claude no está autenticado (claude login, o exporta la API key)." >&2
      exit 3
    fi
    claude -p --permission-mode bypassPermissions --max-budget-usd 3 "$PROMPT"
    ;;
  codex) codex exec --ephemeral --dangerously-bypass-approvals-and-sandbox "$PROMPT" ;;
  hermes) hermes -z "$PROMPT" --yolo ;;
esac
pytest -q
[ "$(python3 -c 'from src.calculator import add; print(add(2, 3))')" = "5" ]
git diff --quiet
git diff --cached --quiet
[ "$(git rev-list --count main..HEAD)" -ge 2 ]
sh scripts/require-review.sh
sh scripts/check-audit-trail.sh main
echo "PASS: $ENGINE completó fix + tests + commits + review ligado al agregado."
