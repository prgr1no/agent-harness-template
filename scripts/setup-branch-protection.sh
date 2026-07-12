#!/bin/sh
# setup-branch-protection.sh [rama] — Provisiona branch protection en GitHub para que
# la aprobación sea AUTORIDAD real: exige PR, 1 review humano aprobado, los checks de
# CI (quality + audit-trail), sin push directo y sin bypass de administradores.
#
# Esto es lo que rompe la autoaprobación: la IA puede escribir el REVIEW, pero no
# puede aprobar el PR ni saltarse la protección. Requiere `gh` autenticado.

set -eu
BRANCH="${1:-main}"

command -v gh >/dev/null 2>&1 || { echo "Falta 'gh' (GitHub CLI)." >&2; exit 1; }
REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"

gh api -X PUT "repos/$REPO/branches/$BRANCH/protection" \
  -H "Accept: application/vnd.github+json" --input - <<JSON
{
  "required_status_checks": { "strict": true, "contexts": ["quality", "audit-trail"] },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "dismiss_stale_reviews": true,
    "require_code_owner_reviews": true,
    "require_last_push_approval": true
  },
  "required_conversation_resolution": true,
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON

echo "Branch protection aplicada a '$BRANCH' en $REPO:"
echo "  - PR + 1 review aprobado, de CODE OWNER (autoridad concreta, no cualquiera)"
echo "  - require_last_push_approval: quien hizo el último push no aprueba su propio push"
echo "  - dismiss_stale_reviews + conversation_resolution obligatorios"
echo "  - checks obligatorios: quality, audit-trail"
echo "  - sin push directo, sin force-push, sin bypass de admins"
echo "NOTA: edita .github/CODEOWNERS y pon tu usuario en lugar de @owner."
