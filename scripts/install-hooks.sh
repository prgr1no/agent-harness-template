#!/bin/sh
# install-hooks.sh — Instala pre-commit y pre-push en .git/hooks/. Ejecutalo una vez
# tras clonar/copiar la plantilla:
#   sh scripts/install-hooks.sh
# Idempotente. Necesario porque .git/hooks/ no se versiona.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HOOK_DIR="$ROOT/.git/hooks"

if [ ! -d "$ROOT/.git" ]; then
  echo "No es un repo git (falta .git). Ejecuta 'git init' primero." >&2
  exit 1
fi

# El scaffold debe tener un commit inicial antes de instalar los hooks.
if ! git -C "$ROOT" rev-parse HEAD >/dev/null 2>&1; then
  echo "AVISO: el repo no tiene commits todavía." >&2
  echo "Haz primero el commit del scaffold y LUEGO instala el hook:" >&2
  echo "  git add -A && git commit -m 'chore: scaffold' && sh scripts/install-hooks.sh" >&2
  exit 1
fi

mkdir -p "$HOOK_DIR"
for h in pre-commit pre-push; do
  if ln -sf "../../scripts/git-hooks/$h" "$HOOK_DIR/$h" 2>/dev/null; then
    echo "git $h enlazado a scripts/git-hooks/$h"
  else
    cp "$ROOT/scripts/git-hooks/$h" "$HOOK_DIR/$h"
    echo "git $h copiado a .git/hooks/"
  fi
  chmod +x "$HOOK_DIR/$h" 2>/dev/null || true
done
echo "Listo. pre-commit (secretos+lint) y pre-push (gate de review) activos para"
echo "cualquier commit/push, sea cual sea el agente."
