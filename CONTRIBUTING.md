# Contribuir

> *Contributions welcome. Docs are in Spanish; PRs and issues in English are fine.*

Gracias por querer contribuir. Este repo tiene un gate poco habitual — el
**audit-trail** — que conviene entender antes de abrir una PR de código.

## Flujo

1. Haz fork (o rama, si tienes acceso) y trabaja en una **rama feature**.
2. Abre una PR contra `main`. La CI ejecuta dos jobs:
   - **`quality`**: ruff, mypy, bandit, pytest, escaneo de secretos y la batería
     del harness (`scripts/verify-agent-harness.sh`).
   - **`audit-trail`** (solo PRs): exige un review versionado APROBADO **ligado al
     diff exacto de la PR** (ver abajo).
3. El merge requiere además la aprobación de un code owner (branch protection).

## El gate audit-trail

- **PRs solo de documentación** (`*.md`, `docs/`, `LICENSE`, `.gitkeep`) **pasan sin
  review versionado.** Si tu PR no toca código, no tienes que hacer nada especial.
- **PRs con código** necesitan un fichero `.claude/reviews/REVIEW-T<n>.md`
  committeado en la rama, con este formato exacto:

  ```markdown
  # REVIEW
  ## Veredicto
  APROBADO
  ## Ticket
  T-42
  ## Diff
  <hash del scope>
  ```

  El `<hash del scope>` liga el review al diff agregado de la rama contra su base
  (`base...HEAD`, excluyendo `.claude/reviews/`). Calcúlalo desde tu rama con:

  ```bash
  sh -c '. scripts/lib/scope.sh; scope_hash "$(resolve_base)"'
  ```

  Si cambias cualquier cosa después de escribir el review, el hash deja de
  coincidir y la CI falla con "hash ajeno": recalcula y actualiza el fichero.

En el flujo normal del template ese review lo escribe el agente `security-auditor`
tras auditar la rama (3 ejes: seguridad, estándares, spec). Como contribuidor
humano puedes escribirlo tú: el review versionado documenta *que se auditó qué*;
la **autoridad** real es la aprobación humana del code owner en la PR.

## Convenciones

- **Commits**: [Conventional Commits](https://www.conventionalcommits.org/) en
  inglés e imperativo — `feat:`, `fix:`, `refactor:`, `docs:`, `chore:`, `test:`,
  `security:`. Un commit por cambio lógico.
- **Shell**: los scripts del harness son POSIX `sh` salvo las baterías de test
  (bash). Pasa `shellcheck` antes de enviar.
- **Estándares de código**: [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md).

## Entorno local

```bash
sh scripts/install-hooks.sh            # instala pre-commit (secretos+lint) y pre-push (gate)
bash scripts/verify-agent-harness.sh   # batería completa de ambos gates
sh scripts/doctor.sh                   # diagnóstico del montaje
```

Los ficheros del framework (`scripts/`, `.claude/`, `.github/`, `AGENTS.md`,
`docs/CONVENTIONS.md`) están protegidos por CODEOWNERS: cambios ahí requieren
aprobación del owner y suelen necesitar casos nuevos en el harness.
