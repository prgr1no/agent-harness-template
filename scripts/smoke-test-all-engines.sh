#!/bin/sh
# smoke-test-all-engines.sh — Ejecuta smoke-test-engine.sh para los tres motores y
# resume: exit 1 si alguno falla, 3 si alguno se omitió (SKIP != soporte verificado).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAIL=0
SKIP=0
for engine in claude codex hermes; do
  echo "== smoke: $engine =="
  "$ROOT/scripts/smoke-test-engine.sh" "$engine"
  rc=$?
  case "$rc" in 0) : ;; 3) SKIP=$((SKIP+1)) ;; *) FAIL=$((FAIL+1)) ;; esac
done
echo "Resultado: $FAIL fallo(s), $SKIP omitido(s)."
[ "$FAIL" -eq 0 ] || exit 1
[ "$SKIP" -eq 0 ] || exit 3
