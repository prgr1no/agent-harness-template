#!/bin/sh
# require-review.sh — Gate de RAMA (se dispara en pre-push). Verifica que el diff de la
# rama contra su base (base...HEAD, excl. reviews) esté cubierto por un REVIEW APROBADO
# ligado a ese hash. Usa la MISMA lib (scope.sh) que el CI, así certifican lo mismo.
#
# No es la autoridad (eso es el review humano del PR); es disciplina local: no empujar
# código de rama sin auditar. Exit 0 = permite; Exit 2 = bloquea.

set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
. "$ROOT/lib/scope.sh"

# El gate solo confía en la config del repo: AUDIT_BASE_REF (env) vale para
# herramientas de solo lectura (calcular hashes de scope), no para decidir si
# se puede empujar — un agente podría anteponerla al push y vaciar el diff.
unset AUDIT_BASE_REF

# audit.baseRef es config escribible por el agente: el gate solo acepta valores
# que RESUELVAN a una rama remota (refs/remotes/...). HEAD, SHAs sueltos, tags,
# ramas locales — incl. heads/<rama>, refs/heads/<rama> o una rama local que
# sombree a origin/<rama> — vaciarían el diff auditado igual que la env recién
# descartada. Se resuelve el nombre SIMBÓLICO real: cualquier atajo de git
# desemboca en su ref canónico y se juzga el prefijo. Si el valor no resuelve
# aún (origin/<rama> antes del primer push), resolve_base hará su fallback.
# (Ataja la deriva barata; el sabotaje local queda fuera del modelo — la
# autoridad es el PR. Ver SECURITY.md.)
CFG_BASE="$(git config --get audit.baseRef 2>/dev/null || true)"
if [ -n "$CFG_BASE" ]; then
  SYM="$(git rev-parse --symbolic-full-name "$CFG_BASE" 2>/dev/null || true)"
  case "$SYM" in
    refs/remotes/*) : ;;
    "")
      if git rev-parse --verify "$CFG_BASE^{commit}" >/dev/null 2>&1; then
        echo "BLOQUEADO: audit.baseRef ('$CFG_BASE') es un commit suelto, no una rama remota." >&2
        exit 2
      fi ;;
    *)
      echo "BLOQUEADO: audit.baseRef ('$CFG_BASE') resuelve a '$SYM', no a una" >&2
      echo "rama remota (refs/remotes/...). Corrige la config del repo." >&2
      exit 2 ;;
  esac
fi

BASE="$(resolve_base || true)"
if [ -z "$BASE" ]; then
  echo "BLOQUEADO: no puedo resolver la rama de integración." >&2
  echo "Configura audit.baseRef (p. ej. git config audit.baseRef origin/main)." >&2
  exit 2
fi
scope_needs_review "$BASE" || exit 0        # solo docs: no requiere review

if review_ok "$BASE"; then
  exit 0
fi

echo "BLOQUEADO: el diff de la rama (base $(git rev-parse --short "$BASE")...HEAD) no" >&2
echo "está cubierto por un REVIEW APROBADO ligado a su hash ($(scope_hash "$BASE"))." >&2
echo "Pasa el auditor sobre el diff de la rama y que commitee el REVIEW antes de push." >&2
exit 2
