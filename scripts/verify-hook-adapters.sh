#!/usr/bin/env bash
# verify-hook-adapters.sh — Batería de la capa de sesión de Claude Code
# (.claude/hooks/), portada del ciclo de auditoría de un proyecto interno previo
# (3×RECHAZADO → fixes → APROBADO).
#
#   - require-review.sh: los matchers de hooks de settings.json solo casan
#     NOMBRES de herramienta ("Bash"); es el adaptador quien detecta la
#     invocación real de `git push` tokenizando con shlex. Casos:
#     metacaracteres pegados, multilínea, comentarios, heredocs (prosa, no
#     comando), opciones globales de git, prefijos de entorno, strings entre
#     comillas e input imparseable (fail-open documentado; el backstop es el
#     git pre-push + CI).
#   - protect-configs.sh: bloquea por RUTA objetivo (tool_input.file_path),
#     nunca por el contenido escrito.
#   - block-secrets.sh: evalúa tool_input.command, nunca el JSON completo del
#     hook (el cwd/la descripción contaminaban los patrones).
#
# FALLA (exit 1) si algún caso no se comporta como se documenta. Se invoca
# desde verify-agent-harness.sh (y por tanto corre en CI).

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAILS=0
pass() { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
fail() { printf '  \033[31mFAIL\033[0m %s\n' "$1"; FAILS=$((FAILS+1)); }

# Sandbox: adaptadores reales + stub del gate que devuelve 42 si es invocado.
SANDBOX="$(mktemp -d)"
trap 'rm -r "$SANDBOX"' EXIT
mkdir -p "$SANDBOX/.claude/hooks" "$SANDBOX/scripts/lib"
cp "$ROOT/.claude/hooks/require-review.sh" "$SANDBOX/.claude/hooks/"
cp "$ROOT/.claude/hooks/protect-configs.sh" "$SANDBOX/.claude/hooks/"
cp "$ROOT/.claude/hooks/block-secrets.sh" "$SANDBOX/.claude/hooks/"
cp "$ROOT/scripts/lib/checks.sh" "$SANDBOX/scripts/lib/"
printf '#!/bin/sh\nexit 42\n' > "$SANDBOX/scripts/require-review.sh"
chmod +x "$SANDBOX/scripts/require-review.sh"
GATE_HIT=42   # exit del stub: el adaptador detectó el push e invocó el gate

as_json() {   # comando crudo -> JSON de hook PreToolUse(Bash)
  printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.stdin.read()}}))'
}
push_rc() { as_json "$1" | sh "$SANDBOX/.claude/hooks/require-review.sh" >/dev/null 2>&1; echo $?; }
expect_push()    { [ "$(push_rc "$2")" -eq "$GATE_HIT" ] && pass "detecta: $1" || fail "NO detecta: $1"; }
expect_no_push() { [ "$(push_rc "$2")" -eq 0 ] && pass "ignora: $1" || fail "falso positivo: $1"; }

echo "verify-hook-adapters: detección de git push en el adaptador de sesión (24 casos)"

# --- positivos: el gate debe dispararse ---
expect_push "push simple" 'git push'
expect_push "push con argumentos" 'git push origin main --force-with-lease'
expect_push "encadenado con &&" 'git add -A && git push'
expect_push "; pegado al token anterior" 'git add -A; git push'
expect_push "; pegado sin espacios" 'git add -A;git push'
expect_push "& como separador" 'git commit -m "wip" & git push'
expect_push "subshell" '(git push)'
expect_push "multilínea: push en la 2ª línea" 'git add -A
git push'
expect_push "un comentario no se traga el salto de línea" 'git add -A  # stage
git push'
expect_push "opción global git -C" 'git -C /srv/repo push'
expect_push "prefijo de entorno + git -c" 'FOO=bar git -c user.name=x push'
expect_push "push tras el terminador de un heredoc" 'cat > notes.txt <<EOF
prosa inofensiva
EOF
git push'

# --- negativos: prosa y strings no disparan ---
expect_no_push "push citado en mensaje de commit" 'git commit -m "ready to git push"'
expect_no_push "push entre comillas simples" "echo 'git push'"
expect_no_push "string multilínea entre comillas" 'git commit -m "línea 1
git push
línea 3"'
expect_no_push "git pushup no es push" 'git pushup'
expect_no_push "push fuera de posición de comando" 'echo git push'
expect_no_push "encadenado sin push" 'git add -A && git commit -m x'
expect_no_push "prosa de heredoc que menciona el push" "cat >> docs/devlog.md <<'EOF'
El gate bloquea (git push) sin review aprobado.
EOF"
expect_no_push "dos heredocs de prosa" 'cat > a.md <<EOF
sobre git push aquí
EOF
cat > b.md <<EOF
y git push allá
EOF'
expect_no_push "heredoc <<- con terminador indentado" 'cat <<-DOC
	git push
	DOC'
expect_no_push "comilla sin cerrar: fail-open documentado" 'git push "sin cerrar'
expect_no_push "push citado en un grep" 'grep -rn "git push" docs/'
[ "$(printf '%s' no-es-json | sh "$SANDBOX/.claude/hooks/require-review.sh" >/dev/null 2>&1; echo $?)" -eq 0 ] \
  && pass "ignora: JSON malformado (fail-open)" || fail "falso positivo: JSON malformado"

echo "verify-hook-adapters: protect-configs bloquea por ruta, no por contenido (4 casos)"

prot_rc() {   # file_path content -> exit del adaptador
  python3 -c 'import json,sys; print(json.dumps({"tool_input":{"file_path":sys.argv[1],"content":sys.argv[2]}}))' "$1" "$2" \
    | sh "$SANDBOX/.claude/hooks/protect-configs.sh" >/dev/null 2>&1; echo $?
}
[ "$(prot_rc .claude/settings.json '{}')" -eq 2 ] && pass "bloquea: .claude/settings.json" || fail "no bloqueó settings.json"
[ "$(prot_rc scripts/lib/checks.sh x)" -eq 2 ] && pass "bloquea: scripts/lib/checks.sh" || fail "no bloqueó scripts/lib/"
[ "$(prot_rc .claude/hooks/require-review.sh x)" -eq 2 ] && pass "bloquea: .claude/hooks/" || fail "no bloqueó .claude/hooks/"
[ "$(prot_rc docs/notas.md 'los adaptadores viven en .claude/hooks/ y scripts/lib/')" -eq 0 ] \
  && pass "permite: doc cuyo contenido menciona rutas protegidas" || fail "bloqueó un doc por su contenido"

echo "verify-hook-adapters: block-secrets evalúa el comando, no el JSON completo (3 casos)"

sec_rc() {    # comando -> exit del adaptador, con cwd/descripción "ruidosos" en el JSON
  python3 -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]},"cwd":"/home/user/proyecto/","description":sys.argv[2]}))' "$1" "$2" \
    | sh "$SANDBOX/.claude/hooks/block-secrets.sh" >/dev/null 2>&1; echo $?
}
[ "$(sec_rc 'ls docs' 'limpieza rm -rf de temporales')" -eq 0 ] \
  && pass "permite: comando benigno con descripción que menciona borrados" || fail "la descripción del JSON disparó el patrón"
[ "$(sec_rc 'rm -rf cache_local' 'borra un directorio relativo')" -eq 0 ] \
  && pass "permite: borrado recursivo relativo (sin barra en el comando)" || fail "el cwd del JSON contaminó el patrón de borrado"
[ "$(sec_rc 'git add .env' 'stagea config')" -eq 2 ] \
  && pass "bloquea: stagear un fichero de secretos" || fail "dejó stagear el fichero de secretos"

echo ""
if [ "$FAILS" -eq 0 ]; then echo "TODO OK: la capa de sesión se comporta como se documenta."; exit 0; fi
echo "$FAILS caso(s) fallaron."; exit 1
