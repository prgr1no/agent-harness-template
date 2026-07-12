#!/bin/sh
# doctor.sh — Comprueba que el harness está bien montado. Úsalo tras clonar/instalar y
# cuando algo "no bloquea como debería". Exit != 0 si falta algo crítico.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
WARN=0; CRIT=0
ok()   { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
warn() { printf '  \033[33mWARN\033[0m %s\n' "$1"; WARN=$((WARN+1)); }
crit() { printf '  \033[31mCRIT\033[0m %s\n' "$1"; CRIT=$((CRIT+1)); }

echo "doctor: estado del harness"

# 1) git hooks instalados
for name in pre-commit pre-push; do
  HOOK="$ROOT/.git/hooks/$name"
  if [ -e "$HOOK" ]; then ok "git $name instalado"; else
    crit "git $name NO instalado — ejecuta: sh scripts/install-hooks.sh"
  fi
done

# 2) dependencias
command -v git      >/dev/null 2>&1 && ok "git presente"      || crit "falta git"
command -v python3  >/dev/null 2>&1 && ok "python3 presente"  || crit "falta python3 (la capa de sesión y la batería del harness fallan sin él)"
command -v ruff     >/dev/null 2>&1 && ok "ruff presente"     || warn "falta ruff (lint no bloquea en local)"
command -v gitleaks >/dev/null 2>&1 && ok "gitleaks presente" || warn "falta gitleaks (secretos solo heurístico en local)"

# 3) el gate se comporta (harness)
if bash "$ROOT/scripts/verify-agent-harness.sh" >/dev/null 2>&1; then
  ok "verify-agent-harness pasa"; else crit "verify-agent-harness FALLA"; fi

# 4) remoto y branch protection
# La rama protegida se deriva de audit.baseRef (bootstrap --base), no se asume main.
BRANCH="$(git config --get audit.baseRef 2>/dev/null | sed 's|^refs/remotes/||; s|^[^/]*/||')"
[ -n "$BRANCH" ] || BRANCH=main
if git remote get-url origin >/dev/null 2>&1; then
  ok "remoto 'origin' configurado"
  if command -v gh >/dev/null 2>&1; then
    REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || echo '')"
    # gh api imprime el cuerpo de error por stdout aunque falle: hay que vaciar P
    # si el comando falla, o un 404 se confunde con "protección activa".
    P="$(gh api "repos/$REPO/branches/$BRANCH/protection" 2>/dev/null)" || P=""
    if [ -z "$P" ]; then
      warn "branch protection NO detectada en '$BRANCH' — ejecuta: sh scripts/setup-branch-protection.sh"
    else
      ok "branch protection activa en $BRANCH"
      # Valida campos concretos parseando el JSON (un grep sobre el texto depende
      # del orden de serialización del servidor: enforce_admins pone url ANTES de
      # enabled y el patrón "literal" no casa nunca).
      FLAGS="$(printf '%s' "$P" | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
pr = d.get("required_pull_request_reviews") or {}
sc = d.get("required_status_checks") or {}
ctx = list(sc.get("contexts") or [])
ctx += [c.get("context") for c in (sc.get("checks") or []) if isinstance(c, dict)]
print("owner=%s" % (pr.get("require_code_owner_reviews") is True))
print("lastpush=%s" % (pr.get("require_last_push_approval") is True))
print("admins=%s" % ((d.get("enforce_admins") or {}).get("enabled") is True))
print("audit=%s" % ("audit-trail" in ctx))
' 2>/dev/null)"
      echo "$FLAGS" | grep -q '^owner=True$' \
        && ok "  require_code_owner_reviews" || warn "  falta require_code_owner_reviews"
      echo "$FLAGS" | grep -q '^lastpush=True$' \
        && ok "  require_last_push_approval" || warn "  falta require_last_push_approval"
      echo "$FLAGS" | grep -q '^admins=True$' \
        && ok "  enforce_admins" || warn "  falta enforce_admins"
      echo "$FLAGS" | grep -q '^audit=True$' \
        && ok "  check audit-trail exigido" || warn "  falta el check audit-trail"
    fi
  else
    warn "falta 'gh'; no puedo verificar branch protection"
  fi
else
  warn "sin remoto: la autoridad (PR + branch protection) no aplica aún"
fi

echo ""
[ "$CRIT" -gt 0 ] && { echo "$CRIT crítico(s), $WARN aviso(s)."; exit 1; }
echo "Sin críticos ($WARN aviso/s)."
exit 0
