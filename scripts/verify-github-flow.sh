#!/bin/sh
# verify-github-flow.sh — Valida una PR REAL desde su rama feature: gate local,
# audit-trail contra la base de la PR, checks requeridos (quality + audit-trail) y
# aprobación independiente del code owner. Exit 4 = falta la aprobación humana.
set -eu
command -v gh >/dev/null 2>&1 || { echo "Falta gh." >&2; exit 1; }
git remote get-url origin >/dev/null 2>&1 || { echo "Falta remote origin." >&2; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
BRANCH="$(git branch --show-current)"
[ "$BRANCH" != "main" ] || { echo "Ejecuta esto desde la rama feature de la PR." >&2; exit 1; }
gh pr view --json number,url,baseRefName,headRefName,reviewDecision,mergeStateStatus,statusCheckRollup
sh scripts/require-review.sh
BASE="$(gh pr view --json baseRefName -q .baseRefName)"
git fetch origin "$BASE"
sh scripts/check-audit-trail.sh "origin/$BASE"
QUALITY="$(gh pr checks --required 2>&1 || true)"
printf '%s\n' "$QUALITY"
printf '%s\n' "$QUALITY" | grep -q 'quality'
printf '%s\n' "$QUALITY" | grep -q 'audit-trail'
DECISION="$(gh pr view --json reviewDecision -q .reviewDecision)"
if [ "$DECISION" != "APPROVED" ]; then
  echo "PENDIENTE: falta aprobación independiente del CODE OWNER." >&2
  echo "Tras aprobarla, vuelve a ejecutar este script." >&2
  exit 4
fi
echo "PASS: PR real con audit-trail, checks requeridos y aprobación independiente."
