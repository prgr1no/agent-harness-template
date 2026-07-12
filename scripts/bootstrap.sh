#!/bin/sh
# bootstrap.sh — Montaje obligatorio de una instancia de la plantilla, en un comando:
# sustituye @owner en CODEOWNERS, enlaza las skills de Hermes, fija audit.baseRef,
# commit del scaffold, remoto, primer push, git hooks, branch protection (salvo
# --skip-protection) y doctor. Idempotente: re-ejecutable sin efectos; en re-runs
# solo commitea lo que el propio bootstrap toca (nunca `git add -A` sobre trabajo ajeno).
#   sh scripts/bootstrap.sh --owner @usuario --remote URL [--base main] [--skip-protection]
set -eu
OWNER=""
REMOTE=""
BASE="main"
SKIP_PROTECTION=false
usage() { echo "uso: $0 --owner @usuario|@org/equipo --remote URL [--base main] [--skip-protection]" >&2; exit 2; }
while [ "$#" -gt 0 ]; do
  case "$1" in
    --owner) OWNER="${2:-}"; shift 2 ;;
    --remote) REMOTE="${2:-}"; shift 2 ;;
    --base) BASE="${2:-}"; shift 2 ;;
    --skip-protection) SKIP_PROTECTION=true; shift ;;
    *) usage ;;
  esac
done
[ -n "$OWNER" ] && [ -n "$REMOTE" ] || usage
case "$OWNER" in @*) : ;; *) OWNER="@$OWNER" ;; esac
case "$OWNER" in *[!A-Za-z0-9_@/.-]*) echo "owner inválido: $OWNER" >&2; exit 2 ;; esac
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[ -d .git ] || git init -q -b "$BASE"
# sed -i no es portable (BSD/macOS exige sufijo): reescritura vía fichero temporal.
if grep -q '@owner' .github/CODEOWNERS; then
  tmp="$(mktemp)"
  sed "s|@owner|$OWNER|g" .github/CODEOWNERS > "$tmp"
  mv "$tmp" .github/CODEOWNERS
fi
grep -q '@owner' .github/CODEOWNERS && { echo "FALLO: CODEOWNERS conserva @owner." >&2; exit 1; }
# Enlaza las skills para Hermes. Relativo al DIRECTORIO del enlace (.agents/),
# no al cwd; y un enlace roto previo ([ -L ] sin [ -e ]) se reemplaza.
if [ ! -e .agents/skills ]; then
  [ -L .agents/skills ] && rm .agents/skills
  ln -s ../.claude/skills .agents/skills
fi
git config audit.baseRef "origin/$BASE"
git config user.name >/dev/null 2>&1 || git config user.name "project-bootstrap"
git config user.email >/dev/null 2>&1 || git config user.email "bootstrap@localhost"
if ! git rev-parse HEAD >/dev/null 2>&1; then
  # Repo virgen: el scaffold completo es el commit inicial.
  git add -A
  git commit -q -m "chore: scaffold"
else
  # Re-run o flujo "Use this template": stage SOLO lo que toca el bootstrap.
  git add .github/CODEOWNERS
  [ -e .agents/skills ] && git add .agents/skills
  git diff --cached --quiet || git commit -q -m "chore: configure agent harness"
  if ! git diff --quiet || [ -n "$(git ls-files --others --exclude-standard)" ]; then
    echo "AVISO: hay cambios ajenos al bootstrap sin commitear; se dejan tal cual." >&2
  fi
fi
if git remote get-url origin >/dev/null 2>&1; then git remote set-url origin "$REMOTE"; else git remote add origin "$REMOTE"; fi
git push -u origin "$BASE"
sh scripts/install-hooks.sh
[ "$SKIP_PROTECTION" = true ] || sh scripts/setup-branch-protection.sh "$BASE"
sh scripts/doctor.sh
echo "Bootstrap completo: owner=$OWNER, base=$BASE, remote=$REMOTE"
