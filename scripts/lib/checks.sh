#!/bin/sh
# checks.sh — Lógica compartida de los hooks, AGNÓSTICA DEL MOTOR.
# Se sourcea desde los adaptadores de cada motor (Claude Code, Hermes) y desde el
# git hook. Los adaptadores solo extraen el input (comando / ruta) del formato de su
# motor y llaman a estas funciones. Así la lógica vive UNA vez.

# secret_check: bloquea (return 2) si el texto/comando puede filtrar o commitear
# secretos, o es un borrado destructivo. return 0 = permitido.
secret_check() {
  case "$1" in
    *git*add*.env*|*git*commit*.env*|*git*add*.pem*|*git*add*.key*)
      echo "BLOQUEADO: intento de stagear/commitear ficheros de secretos." >&2; return 2 ;;
  esac
  case "$1" in
    *cat*.env*|*echo*API_KEY*|*echo*SECRET*|*echo*TOKEN*|*echo*PASSWORD*)
      echo "BLOQUEADO: el comando podría exponer secretos." >&2; return 2 ;;
  esac
  case "$1" in
    *rm*-rf*/*) echo "BLOQUEADO: borrado recursivo peligroso." >&2; return 2 ;;
  esac
  return 0
}

# protect_check: bloquea (return 2) si el texto toca un fichero de framework.
protect_check() {
  for pattern in ".claude/hooks/" ".claude/agents/" ".claude/skills/" ".claude/settings.json" \
                 ".agents/hooks/" ".agents/skills/" \
                 "scripts/lib/" "scripts/require-review.sh" "scripts/git-hooks/" \
                 "scripts/install-hooks.sh" "scripts/verify-agent-harness.sh" "scripts/verify-hook-adapters.sh" \
                 "scripts/check-audit-trail.sh" "scripts/setup-branch-protection.sh" \
                 "scripts/bootstrap.sh" "scripts/smoke-test-engine.sh" \
                 "scripts/smoke-test-all-engines.sh" "scripts/verify-github-flow.sh" \
                 "scripts/doctor.sh" "scripts/verify.sh" "scripts/check_module_sizes.py" \
                 ".github/" \
                 "docs/CONVENTIONS.md" "CLAUDE.md" "AGENTS.md"; do
    case "$1" in
      *"$pattern"*)
        echo "BLOQUEADO: '$pattern' es config de framework. Solo el owner puede tocarlo." >&2
        return 2 ;;
    esac
  done
  return 0
}

# scan_file_secrets: avisa (no bloquea, return 0) de patrones tipo secreto en un fichero.
scan_file_secrets() {
  f="$1"; [ -f "$f" ] || return 0
  found=""
  while IFS= read -r line; do
    case "$line" in
      *API_KEY=*|*SECRET=*|*TOKEN=*|*PASSWORD=*|*Bearer\ *|*sk-*|*ghp_*)
        found="${found}  asignación tipo secreto (valor redactado)
" ;;
    esac
  done < "$f"
  if grep -qE '[0-9a-fA-F]{32,}' "$f" 2>/dev/null; then
    found="${found}  cadena hex larga (posible secreto/hash)
"
  fi
  if [ -n "$found" ]; then
    echo "AVISO: posibles secretos en $f:" >&2
    printf '%s' "$found" >&2
  fi
  return 0
}
