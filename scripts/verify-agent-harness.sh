#!/usr/bin/env bash
# verify-agent-harness.sh — Prueba los DOS gates que corren de verdad:
#   - scripts/require-review.sh   (pre-push, disciplina local)
#   - scripts/check-audit-trail.sh (CI, rastro autoritativo)
# Ambos usan la misma lib (scope.sh), así que certifican el mismo objeto base...HEAD.
# Intenta bypasses conocidos y FALLA (exit 1) si alguno cuela. Corre en CI.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
GATE="$ROOT/require-review.sh"
CI="$ROOT/check-audit-trail.sh"
FAILS=0
pass() { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
fail() { printf '  \033[31mFAIL\033[0m %s\n' "$1"; FAILS=$((FAILS+1)); }

new_repo() {
  d="$(mktemp -d)"
  git -C "$d" init -q -b main
  git -C "$d" config user.email t@t.com; git -C "$d" config user.name t
  mkdir -p "$d/.claude/reviews"
  ( cd "$d" && echo scaffold > README.md && git add -A && git commit -q -m scaffold )
  echo "$d"
}
feat()      { ( cd "$1" && git checkout -q -b "${2:-feat}" ); }
add_code()  { ( cd "$1" && mkdir -p src && echo "$3" > "src/$2" && git add "src/$2" && git commit -q -m "c $2" ); }
add_doc()   { ( cd "$1" && echo "doc" > "$2" && git add "$2" && git commit -q -m "doc" ); }
# bhash usa scope_hash de la lib (no un diff duplicado): así el hash esperado y el
# del gate son POR CONSTRUCCIÓN el mismo objeto, también bajo config de git hostil.
bhash()     { ( cd "$1" && b=$(git merge-base main HEAD) && . "$ROOT/lib/scope.sh" && scope_hash "$b" ); }
review()    { # repo verdict ticket hash  -> escribe y commitea el review
  ( cd "$1" && { echo "# REVIEW"; echo "## Veredicto"; echo "$2"; echo "## Ticket"; echo "$3"; echo "## Diff"; echo "$4"; } > .claude/reviews/REVIEW-T01.md
    git add .claude/reviews/REVIEW-T01.md && git commit -q -m review ); }
gate() { ( cd "$1" && sh "$GATE" >/dev/null 2>&1 ); }
ci()   { ( cd "$1" && sh "$CI" main >/dev/null 2>&1 ); }

echo "verify-agent-harness: gate local (pre-push) + gate de CI (audit-trail)"

# --- Gate local (require-review) ---
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(1)"
gate "$r"; [ $? -eq 2 ] && pass "rama con código sin review → bloqueado" || fail "código sin review coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(2)"; review "$r" APROBADO T-01 "$(bhash "$r")"
gate "$r"; [ $? -eq 0 ] && pass "review ligado al diff de rama → permitido" || fail "review válido no permitió"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(3)"; review "$r" APROBADO T-01 "deadbeef"
gate "$r"; [ $? -eq 2 ] && pass "hash que no coincide → bloqueado" || fail "hash erróneo coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(4)"; review "$r" "NO APROBADO" T-01 "$(bhash "$r")"
gate "$r"; [ $? -eq 2 ] && pass "'NO APROBADO' → bloqueado" || fail "'NO APROBADO' coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(5)"; review "$r" APROBADO "T-" "$(bhash "$r")"
gate "$r"; [ $? -eq 2 ] && pass "ticket 'T-' sin dígito → bloqueado" || fail "ticket 'T-' coló"

r=$(new_repo); feat "$r"; add_doc "$r" NOTES.md
gate "$r"; [ $? -eq 0 ] && pass "rama solo docs → permitido" || fail "solo-docs se bloqueó"

# multi-commit: el review debe cubrir el AGREGADO base...HEAD (P0 que reportó GPT)
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(1)"; add_code "$r" b.py "print(2)"
review "$r" APROBADO T-07 "$(bhash "$r")"
gate "$r"; [ $? -eq 0 ] && pass "multi-commit, review del agregado → permitido" || fail "agregado multi-commit falló"

r=$(new_repo)   # en main, sin rama: no aplica gate de rama
add_code "$r" x.py "print(0)" 2>/dev/null || ( cd "$r" && mkdir -p src && echo x > src/x.py && git add -A && git commit -q -m x )
gate "$r"; [ $? -eq 0 ] && pass "en rama de integración sin diff → no aplica" || fail "gate se disparó en main"

# Un upstream de feature NO puede convertirse en base: el segundo push sigue
# auditando el agregado contra main, no solo lo nuevo desde el push anterior.
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(12)"
( cd "$r" && git branch origin/feat HEAD && git branch --set-upstream-to=origin/feat feat >/dev/null )
add_code "$r" b.py "print(13)"; review "$r" APROBADO T-12 "$(bhash "$r")"
gate "$r"; [ $? -eq 0 ] && pass "upstream feature: se audita agregado contra main" || fail "upstream feature sustituyó a la base"

# Sin rama de integración conocida el gate debe bloquear, no pasar en silencio.
r=$(mktemp -d); git -C "$r" init -q -b topic; git -C "$r" config user.email t@t.com; git -C "$r" config user.name t
( cd "$r" && mkdir -p .claude/reviews src && echo x > src/a.py && git add -A && git commit -q -m x )
gate "$r"; [ $? -eq 2 ] && pass "sin base de integración → bloquea" || fail "sin base de integración pasó en silencio"

# AUDIT_BASE_REF no puede vaciar el scope del gate: la env se ignora al empujar.
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(14)"
( cd "$r" && AUDIT_BASE_REF=HEAD sh "$GATE" >/dev/null 2>&1 ); [ $? -eq 2 ] && pass "AUDIT_BASE_REF no vacía el scope del gate" || fail "AUDIT_BASE_REF puenteó el gate"

# La config audit.baseRef tampoco (bypass simétrico al de la env, vía git config):
# el gate exige forma de rama remota, nunca HEAD/SHAs/ramas locales.
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(15)"
( cd "$r" && git config audit.baseRef HEAD )
gate "$r"; [ $? -eq 2 ] && pass "git config audit.baseRef HEAD no vacía el scope" || fail "config audit.baseRef puenteó el gate"

# Variantes del mismo bypass detectadas en auditoría: rama local por su ref
# canónico, atajo heads/, tag con barra y SHA suelto. Todas deben bloquear.
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(17)"
( cd "$r" && git branch evil HEAD && git config audit.baseRef refs/heads/evil )
gate "$r"; [ $? -eq 2 ] && pass "audit.baseRef refs/heads/<rama> → bloqueado" || fail "rama local vía refs/heads/ coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(18)"
( cd "$r" && git branch evil HEAD && git config audit.baseRef heads/evil )
gate "$r"; [ $? -eq 2 ] && pass "audit.baseRef heads/<rama> → bloqueado" || fail "rama local vía heads/ coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(19)"
( cd "$r" && git tag fake/base HEAD && git config audit.baseRef fake/base )
gate "$r"; [ $? -eq 2 ] && pass "audit.baseRef a tag con barra → bloqueado" || fail "tag con barra coló"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(20)"
( cd "$r" && git config audit.baseRef "$(git rev-parse HEAD)" )
gate "$r"; [ $? -eq 2 ] && pass "audit.baseRef a SHA suelto → bloqueado" || fail "SHA suelto coló"

# Control positivo: una rama remota real en audit.baseRef sigue funcionando.
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(21)"
( cd "$r" && git update-ref refs/remotes/origin/main main && git config audit.baseRef origin/main )
review "$r" APROBADO T-21 "$(bhash "$r")"
gate "$r"; [ $? -eq 0 ] && pass "audit.baseRef legítima (origin/main) → permitido" || fail "baseRef legítima bloqueada"

# El hash del scope NO depende de la config de git del usuario: el auditor firma en
# su máquina y el CI recalcula en un runner limpio; deben ver el MISMO objeto.
# El fixture ejercita CADA config: fichero multilínea con líneas en blanco en el
# contexto (suppressBlankEmpty), dos zonas cambiadas a <25 líneas
# (interHunkContext=25 fusionaría los hunks) y dos ficheros (orderFile reordena).
r=$(new_repo)
( cd "$r" && mkdir -p src \
  && printf 'l1\n\nl3\nl4\nl5\nl6\nl7\nl8\nl9\n\nl11\nl12\nl13\nl14\nl15\nl16\nl17\nl18\n' > src/m.py \
  && git add src/m.py && git commit -q -m base )
feat "$r"
( cd "$r" && sed 's/^l4$/L4/; s/^l14$/L14/' src/m.py > src/m.tmp && mv src/m.tmp src/m.py \
  && git add src/m.py && git commit -q -m mod )
add_code "$r" b.py "print(16)"
h_def=$(bhash "$r")
( cd "$r" && git config diff.noprefix true && git config color.diff always \
  && git config diff.mnemonicPrefix true && git config diff.algorithm histogram \
  && git config diff.context 1 && git config diff.external /bin/false \
  && git config diff.suppressBlankEmpty true && git config diff.interHunkContext 25 \
  && printf 'src/m*\nsrc/b*\n' > of.txt && git config diff.orderFile of.txt )
h_host=$(bhash "$r")
[ "$h_def" = "$h_host" ] && pass "scope_hash inmune a la git config del usuario" || fail "scope_hash cambia con la config local"
review "$r" APROBADO T-16 "$h_def"
gate "$r"; [ $? -eq 0 ] && pass "gate acepta review válido bajo config hostil" || fail "config hostil rompió un review válido"

# --- Gate de CI (check-audit-trail) ---
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(9)"; review "$r" APROBADO T-09 "$(bhash "$r")"
ci "$r"; [ $? -eq 0 ] && pass "CI: código auditado → pasa" || fail "CI bloqueó código auditado"

r=$(new_repo); feat "$r"; add_code "$r" a.py "print(10)"
( cd "$r" && sh "$CI" origin/inexistente >/dev/null 2>&1 ); [ $? -eq 1 ] && pass "CI: base rota → falla ruidosa" || fail "CI pasó con base rota (P0!)"

# review COPIADO de otro diff (hash de otro scope) → CI debe FALLAR
r=$(new_repo); feat "$r"; add_code "$r" a.py "print(11)"; review "$r" APROBADO T-11 "$(echo otro | git -C "$r" hash-object --stdin)"
ci "$r"; [ $? -eq 1 ] && pass "CI: review copiado (hash ajeno) → falla" || fail "review copiado coló en CI"

# --- Cobertura de protect_check ---
# Ningún fichero bajo scripts/ puede quedar fuera de la lista de protegidos sin que
# el harness lo denuncie: un script de gate nuevo y olvidado quedaría editable por
# agentes mientras los docs prometen lo contrario.
uncov=""
while IFS= read -r f; do
  ( . "$ROOT/lib/checks.sh" && protect_check "$f" >/dev/null 2>&1 )
  [ $? -eq 2 ] || uncov="$uncov $f"
done < <(git -C "$ROOT/.." ls-files 'scripts/')
[ -z "$uncov" ] && pass "protect_check cubre todos los ficheros de scripts/" || fail "scripts/ sin proteger:$uncov"

# --- Capa de sesión (adaptadores .claude/hooks/) ---
bash "$ROOT/verify-hook-adapters.sh" || FAILS=$((FAILS+1))

echo ""
if [ "$FAILS" -eq 0 ]; then echo "TODO OK: ambos gates se comportan como se documenta."; exit 0; fi
echo "$FAILS aserción(es) fallaron."; exit 1
