# agent-harness-template

[![ci](https://github.com/prgr1no/agent-harness-template/actions/workflows/ci.yml/badge.svg)](https://github.com/prgr1no/agent-harness-template/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

> *Project template for AI-agent workflows with enforced review gates (git hooks +
> branch protection + CI). Documentation is in Spanish.*

Plantilla para arrancar proyectos con Claude Code siguiendo el modelo
**Claude orquestador + Hermes constructor**, sobre la metodología de skills de
[Matt Pocock](https://github.com/mattpocock/skills) (*workflow enforcement*: la IA
como participante disciplinado del proceso, no como ejecutor de un solo tiro).

## Idea en una frase

En lugar de acumular muchas *skills* que saturan el contexto, montas **un flujo de
trabajo con roles claros**: Claude dirige, Hermes construye, el auditor cierra.

## Estructura

```
agent-harness-template/
├── .claude/
│   ├── agents/
│   │   ├── orchestrator.md       # Claude: dirige el pipeline
│   │   ├── hermes-builder.md     # Hermes: construye con TDD
│   │   └── security-auditor.md   # cierra el ciclo (aprobación obligatoria)
│   ├── hooks/                    # ENFORCEMENT (bloqueos duros, no sugerencias)
│   │   ├── session-start.sh      #   inyecta contexto al arrancar
│   │   ├── block-secrets.sh      #   bloquea filtrar/commitear secretos
│   │   ├── require-review.sh     #   detecta `git push` y lanza el gate de review
│   │   ├── protect-configs.sh    #   protege ficheros de framework
│   │   ├── enforce-lint.sh       #   ruff (formato + lint) automático
│   │   └── scan-output.sh        #   avisa de patrones tipo secreto
│   ├── reviews/                  # veredictos del auditor (REVIEW-*.md)
│   ├── settings.json             # permisos + hooks
│   └── skills/
│       ├── grilling/             # loop de entrevista reutilizable
│       ├── domain-modeling/      # glosario + ADRs (usada por grill-with-docs)
│       ├── grill-me/             # 1. interroga hasta cerrar ambigüedad
│       ├── grill-with-docs/      # 2. alinea dominio → CONTEXT.md + ADRs
│       ├── prototype/            # (opcional) código desechable para dudas de diseño
│       ├── to-spec/              # 3. spec verificable (+ costuras/seams)
│       ├── to-tickets/           # 4. rebanadas verticales (tracer bullets)
│       ├── implement/            # 5. Hermes con TDD → auditar → review humano → commit
│       ├── tdd/                  # disciplina red-green en las costuras
│       └── retro/                # retrospectivas + métricas desde git
├── .agents/                      # adaptador Hermes (hooks $TOOL_INPUT → lib compartida)
├── .github/workflows/ci.yml      # CI: garantía a nivel de repo (backstop)
├── .github/CODEOWNERS            # quién aprueba cambios a la infraestructura de control
├── scripts/
│   ├── lib/checks.sh             # secretos/protect (agnóstico del motor)
│   ├── lib/scope.sh              # definición ÚNICA del diff auditado (local == CI)
│   ├── require-review.sh         # gate de rama (pre-push): review liga base...HEAD
│   ├── git-hooks/pre-commit      # secretos + lint (por commit)
│   ├── git-hooks/pre-push        # gate de review de rama
│   ├── install-hooks.sh          # instala pre-commit y pre-push
│   ├── check-audit-trail.sh      # CI: exige review APROBADO ligado al diff del PR
│   ├── setup-branch-protection.sh # autoridad: PR + code owner + last-push approval
│   ├── doctor.sh                 # verifica montaje + campos de branch protection
│   ├── verify-agent-harness.sh   # prueba ambos gates
│   ├── verify-hook-adapters.sh   # batería de la capa de sesión
│   ├── bootstrap.sh              # montaje obligatorio de una instancia
│   ├── smoke-test-engine.sh      # E2E por motor en repo temporal
│   ├── smoke-test-all-engines.sh # E2E de todos los motores soportados
│   └── verify-github-flow.sh     # valida una PR real
├── docs/
│   ├── CONTEXT.md                # lenguaje de dominio compartido
│   ├── CONVENTIONS.md            # convenciones + lista negra de seguridad
│   ├── METRICS.md                # ¿funciona el harness? (tally; retro lo llena)
│   ├── SUPPORT.md                # qué garantiza cada motor y cómo se verifica
│   ├── CREDITS.md                # atribución (metodología Matt Pocock, MIT)
│   ├── adr/                      # Architecture Decision Records
│   └── retros/                   # retrospectivas generadas por `retro`
├── AGENTS.md                     # instrucciones canónicas para agentes (estándar abierto)
├── CLAUDE.md                     # puntero a AGENTS.md (Claude Code lo lee nativo)
├── CONTRIBUTING.md               # cómo contribuir (incluye el gate audit-trail)
├── SECURITY.md                   # modelo de amenazas y canal de reporte
├── LICENSE                       # GPL-3.0
├── DEVLOG.md                     # memoria de trabajo del agente (se relee tras resets)
├── HUMAN.md                      # canal de peticiones/feedback del owner
├── TASKS.md                      # log del equipo (humanos)
└── README.md
```

## El pipeline

```
grill-me → grill-with-docs → [prototype?] → to-spec → to-tickets → implement → audit → review humano
```

Cada fase produce la entrada de la siguiente. No se salta ninguna (salvo `prototype`,
que es opcional: solo cuando una duda de diseño no se resuelve sobre el papel).

## Cómo arrancar un proyecto nuevo

1. **Instancia la plantilla** y ejecuta el bootstrap obligatorio.

   *Vía A (recomendada):* botón **"Use this template"** en GitHub → crea tu repo →
   clónalo y ejecuta el bootstrap (tolera el `.git` existente):
   ```bash
   git clone https://github.com/tu-org/mi-proyecto.git && cd mi-proyecto
   sh scripts/bootstrap.sh --owner @tu-usuario --remote https://github.com/tu-org/mi-proyecto.git
   ```

   *Vía B:* clona esta plantilla, descarta su historia y apunta a **tu** repo vacío:
   ```bash
   git clone <url-de-esta-plantilla> mi-proyecto && cd mi-proyecto && rm -rf .git
   sh scripts/bootstrap.sh --owner @tu-usuario --remote https://github.com/tu-org/mi-proyecto.git
   ```

   `--remote` apunta siempre a tu propio repo (no al de la plantilla). El bootstrap
   configura CODEOWNERS, remoto, `audit.baseRef`, commit inicial, hooks, primer push,
   branch protection y doctor. El trabajo posterior va en **ramas feature + PR**;
   `main` solo se toca por merge con review humano aprobado y CI en verde.
2. **Arranca tu motor** en esa carpeta (Claude Code, Codex o Hermes). Actuará como
   **orquestador** leyendo `AGENTS.md`. Con Codex/Hermes, ver la tabla de portabilidad
   en `AGENTS.md`.
3. **Lanza el pipeline**: pide al orquestador el objetivo del proyecto. Empezará
   por `grill-me` y te interrogará hasta cerrar toda ambigüedad.
4. El flujo avanza solo: `grill-with-docs` rellena `docs/CONTEXT.md` y los ADRs,
   `to-spec` produce la spec, `to-tickets` la trocea, `implement` delega cada
   ticket en **hermes-builder** (TDD), y **security-auditor** aprueba antes de
   cerrar cada ticket.
5. **`TASKS.md`** refleja en todo momento el estado del pipeline y de cada ticket.

## Principios

- El owner define QUÉ; el equipo decide CÓMO.
- Pocas skills, afiladas y bajo demanda.
- Nada se cierra sin la aprobación del auditor **ni sin el visto bueno humano**.
- El dominio vive en `docs/CONTEXT.md`; las decisiones, en `docs/adr/`.
- Se prueba en **costuras (seams)**: el límite público más alto, cuantas menos mejor.
- Los tickets son **rebanadas verticales**: cruzan todas las capas, no una sola.
- *Implementar enseña*: ante una duda de diseño, un `prototype` desechable antes de la spec.
- **Contexto just-in-time**: punteros y carga bajo demanda; el contexto es finito.
- **`DEVLOG.md`** es la memoria del agente entre sesiones; **`docs/METRICS.md`** dice si el método mejora.

## Enforcement: dos capas, honestas sobre lo que garantizan

Las skills *piden* buen comportamiento. Que se cumpla se sostiene en dos capas — y
conviene ser claro sobre qué asegura cada una:

**1. Disciplina local (git hooks + adaptadores por motor)** — `sh scripts/install-hooks.sh`
instala `pre-commit` (secretos con gitleaks + lint) y `pre-push` (gate de review de
**rama**: no empujas código sin un REVIEW APROBADO ligado al hash del diff `base...HEAD`;
parser estricto — `NO APROBADO`, ticket sin dígito o hash ajeno no cuelan). Atajan la
*deriva*. **No son autoridad**: bajo agente cooperativo la IA puede escribir su review.

**2. AUTORIDAD — PR + branch protection + CODEOWNERS** (`scripts/setup-branch-protection.sh`)
— lo que **rompe la autoaprobación**. `main` exige el review de un **code owner**
(`.github/CODEOWNERS`), `require_last_push_approval` y los checks de CI. La IA escribe
el REVIEW pero no puede aprobar el PR: la aprobación es una identidad concreta e
independiente.

**3. Garantía de repo (`.github/workflows/ci.yml`)** — job `quality` (ruff, mypy,
bandit, pytest, gitleaks, `verify-agent-harness.sh`) + job `audit-trail` que exige un
review versionado APROBADO **ligado al diff del PR**. Gate local y CI usan la misma lib
(`scripts/lib/scope.sh`), así certifican el **mismo objeto**. `sh scripts/doctor.sh`
verifica el montaje y los campos de la protección.

> Probado: `verify-agent-harness.sh` ejerce la batería completa sobre **ambos** gates
> (local y CI) — review falso, `NO APROBADO`, ticket sin dígito, multi-commit agregado,
> base rota, review copiado — y falla si alguno cuela. **Honestamente:** *harness
> cooperativo spec-driven con autoridad en el PR y backstop en CI* — no "imposible de
> saltar" en local, pero sí una cadena de aprobación verificable en el merge.
> El modelo de amenazas completo y el canal de reporte están en [`SECURITY.md`](SECURITY.md);
> cómo pasar el gate en una PR, en [`CONTRIBUTING.md`](CONTRIBUTING.md).

## El mismo patrón a nivel de modelo (API)

En Claude Code, orquestador y Hermes son **subagentes**. Cuando el flujo se ejecuta
contra la API, el mismo patrón "dirige / construye" existe a nivel de modelo con el
**advisor tool** de Anthropic: un *executor* rápido (Hermes → Sonnet/Haiku) que
consulta a mitad de generación a un *advisor* más inteligente (orquestador →
Opus/Fable). Ver [`docs/adr/0002-advisor-tool-mapping.md`](docs/adr/0002-advisor-tool-mapping.md).

## Licencia

Copyright © 2026 prgr1no y contribuidores.

Este proyecto se distribuye bajo **GPL-3.0** ([`LICENSE`](LICENSE)). Incluye
material adaptado de [mattpocock/skills](https://github.com/mattpocock/skills)
(MIT, compatible con GPL-3.0; el aviso original se conserva en
[`docs/CREDITS.md`](docs/CREDITS.md)).

Ten en cuenta que al instanciar la plantilla, los ficheros del harness copiados a tu
proyecto (scripts, hooks, skills, docs del framework) siguen siendo GPL-3.0: si
distribuyes tu proyecto, esas partes conservan la licencia y sus obligaciones. El
código propio que escribas sobre la plantilla es tuyo y lo licencias tú.

## Créditos

La metodología de las skills está adaptada de
[mattpocock/skills](https://github.com/mattpocock/skills) (MIT). Detalle y texto de
licencia en [`docs/CREDITS.md`](docs/CREDITS.md).
