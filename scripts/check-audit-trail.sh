#!/bin/sh
# check-audit-trail.sh <base-ref> — CI: exige que un REVIEW versionado APROBADO cubra
# el diff del PR (base...HEAD, excl. reviews). Usa la MISMA lib (scope.sh) que el gate
# local, así ambos certifican el mismo objeto. La autoridad la da branch protection
# (review humano); esto garantiza que el rastro existe y está ligado al diff.
# Exit 0 ok, 1 falla.

set -eu
BASE_REF="${1:?uso: check-audit-trail.sh <base-ref>}"
ROOT="$(cd "$(dirname "$0")" && pwd)"
. "$ROOT/lib/scope.sh"

# La base DEBE resolver; si no, fallar ruidosamente (no pasar en silencio).
if ! git rev-parse --verify "$BASE_REF^{commit}" >/dev/null 2>&1; then
  echo "FALLO: la base '$BASE_REF' no resuelve. No puedo verificar el rastro." >&2
  exit 1
fi

MB="$(git merge-base "$BASE_REF" HEAD)"

if ! scope_needs_review "$MB"; then
  echo "PR solo docs: sin auditoría requerida."
  exit 0
fi

if review_ok "$MB"; then
  echo "Rastro de auditoría OK: review APROBADO cubre el diff del PR ($(scope_hash "$MB"))."
  exit 0
fi

echo "FALLO: ningún review versionado APROBADO cubre el diff del PR (hash $(scope_hash "$MB"))." >&2
echo "El auditor debe commitear un REVIEW-*.md (Veredicto/Ticket/Diff) del diff de la rama." >&2
exit 1
