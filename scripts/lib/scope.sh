#!/bin/sh
# scope.sh — Definición ÚNICA del "scope" auditado. La comparten el gate local
# (pre-push), el auditor y el CI (audit-trail), para que TODOS certifiquen el MISMO
# objeto: el diff de la rama contra su base (base...HEAD), excluyendo los reviews.
# Antes el auditor firmaba `git diff --cached` y el CI `base...HEAD`: objetos distintos.

# resolve_base: imprime el merge-base de HEAD con la rama de integracion. La base se
# puede fijar con AUDIT_BASE_REF o audit.baseRef; si no, usa main/master. Nunca usa el
# upstream de la feature: origin/feature representa el ultimo push, no la integracion.
resolve_base() {
  configured="${AUDIT_BASE_REF:-$(git config --get audit.baseRef 2>/dev/null || true)}"
  # Fallbacks con refs CUALIFICADOS: un tag o rama local llamado "origin/main"
  # no puede sombrear al candidato por resolución ambigua.
  for cand in "$configured" refs/remotes/origin/main refs/heads/main \
              refs/remotes/origin/master refs/heads/master; do
    [ -n "$cand" ] || continue
    git rev-parse --verify "$cand^{commit}" >/dev/null 2>&1 || continue
    mb=$(git merge-base "$cand" HEAD 2>/dev/null || true)
    [ -n "$mb" ] && { echo "$mb"; return 0; }
  done
  return 1
}

# scope_hash BASE: hash del diff BASE...HEAD excluyendo reviews (portable, git
# hash-object). La forma del diff va CLAVADA: la salida de `git diff` depende de la
# config del usuario (diff.noprefix, color.diff, diff.external, diff.algorithm,
# diff.context, renames, core.abbrev...) y el hash debe ser idéntico en cualquier
# máquina, o el gate local y el CI certificarían objetos distintos con un
# "hash ajeno" imposible de diagnosticar. Lo prueba el caso de config hostil del
# harness (verify-agent-harness.sh).
scope_hash() {
  # GIT_DIFF_OPTS= : la env tendría precedencia sobre --unified y cambiaría el hash.
  GIT_DIFF_OPTS='' git -c diff.noprefix=false -c diff.mnemonicPrefix=false \
      -c diff.algorithm=myers -c diff.relative=false \
      -c diff.indentHeuristic=true -c core.quotePath=true \
      -c diff.suppressBlankEmpty=false -c diff.interHunkContext=0 \
      -c diff.ignoreSubmodules=none -c diff.submodule=short \
    diff --no-color --no-ext-diff --no-renames --no-textconv \
      --unified=3 --full-index -O/dev/null \
      --src-prefix=a/ --dst-prefix=b/ \
      "$1"...HEAD -- . ':(exclude).claude/reviews' \
    | git hash-object --stdin
}

# scope_needs_review BASE: 0 si algún fichero de BASE...HEAD no es documentación.
# -z evita el C-quoting de rutas no ASCII y el word-splitting de rutas con espacios:
# un nombre partido o entrecomillado se clasificaría mal; con -z cada ruta llega entera.
scope_needs_review() {
  needs=$(git diff --name-only -z --no-renames "$1"...HEAD | tr '\0' '\n' | {
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      case "$f" in
        *.md|docs/*|.claude/reviews/*|*.gitkeep|LICENSE) : ;;
        *) echo yes; break ;;
      esac
    done
  })
  [ -n "$needs" ]
}

# review_ok BASE: 0 si existe un REVIEW APROBADO, con ticket T-<n> y hash == scope.
# Parser estricto (verdicto exacto, ticket con dígito, hash en su campo).
review_ok() {
  h=$(scope_hash "$1"); D=".claude/reviews"
  [ -d "$D" ] || return 1
  for r in "$D"/REVIEW-*.md; do
    [ -e "$r" ] || continue
    v=$(awk '/^## Veredicto/{getline;gsub(/^[ \t]+|[ \t]+$/,"");print;exit}' "$r")
    t=$(awk '/^## Ticket/{getline;gsub(/^[ \t]+|[ \t]+$/,"");print;exit}' "$r")
    dh=$(awk '/^## Diff/{getline;gsub(/^[ \t]+|[ \t]+$/,"");print;exit}' "$r")
    [ "$v" = "APROBADO" ] || continue
    case "$t" in
      T-*[!0-9]*|T-) continue ;;
      T-[0-9]*) : ;;
      *) continue ;;
    esac
    [ "$dh" = "$h" ] || continue
    return 0
  done
  return 1
}
