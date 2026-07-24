# AGENTS.md — agent-harness-template

Instrucciones canónicas para cualquier agente de IA que trabaje en este repo
(estándar abierto AGENTS.md, leído por Claude Code, Codex, Cursor, Copilot, Gemini
CLI, etc.). `CLAUDE.md` es solo un puntero a este fichero.

Plantilla para arrancar proyectos con el modelo **Claude orquestador + Hermes
constructor**, sobre la metodología de skills de Matt Pocock (workflow enforcement).
Los estándares de código del proyecto viven, autocontenidos, en
`docs/CONVENTIONS.md`.

## Al arrancar

Lee `HUMAN.md` (peticiones del owner), `DEVLOG.md` (memoria de trabajo) y el contexto
que inyecta `.claude/hooks/session-start.sh`. No precargues el repo entero: contexto
just-in-time.

## Modelo de trabajo

- **Claude = orquestador** (`.claude/agents/orchestrator.md`): dirige el pipeline,
  decide QUÉ y en qué orden, delega la construcción. No escribe código de producto.
  Corre en **Claude Fable 5** (fijado en el frontmatter, `model: claude-fable-5`):
  es el rol de mayor apalancamiento (decide specs y tickets), así que usa el modelo
  más capaz para razonamiento largo. Ver [ADR-0003](docs/adr/0003-model-per-role.md).
- **Hermes/Codex = constructor** (`.claude/agents/hermes-builder.md`): implementa
  tickets cerrados con TDD. No decide alcance. Corre en **Sonnet** — mucho volumen
  de tokens, poca necesidad del modelo más caro. Fijado en el subagente de Claude
  Code (`model: claude-sonnet-5`); para Hermes/Codex es una recomendación de config
  (`docs/SUPPORT.md`).
- **Security Auditor** (`.claude/agents/security-auditor.md`): cierra el ciclo (3 ejes:
  seguridad, estándares, spec). Sin su aprobación no se marca ninguna tarea completada.
  No lleva modelo fijado — hereda el de la sesión que lo invoca.

## Pipeline (no saltar fases)

```
grill-me → grill-with-docs → [prototype?] → to-spec → to-tickets → implement → audit → review humano
```

Cada skill vive en `.claude/skills/<nombre>/SKILL.md`. Cada fase produce la entrada de
la siguiente. `grill-me` y `grill-with-docs` se apoyan en el loop reutilizable
`grilling` (una pregunta cada vez, con respuesta recomendada). `prototype` es opcional:
código desechable para resolver una duda de diseño antes de especificar (*implementar
enseña*). El **review humano** cierra tras la auditoría IA.

## Reglas de oro

- El owner define QUÉ. El equipo decide CÓMO.
- Duda **técnica** → decide, implementa y documenta en `TASKS.md`.
- Duda de **negocio** → única razón para interrumpir al owner.
- Pocas skills, afiladas y bajo demanda: no saturar el contexto.
- `docs/CONTEXT.md` es el lenguaje compartido; toda spec y ticket lo usan.
- Decisiones de arquitectura → ADR en `docs/adr/`.
- Se prueba en **costuras (seams)**: el límite público más alto, cuantas menos mejor.
- Los tickets son **rebanadas verticales** (tracer bullets), no rebanadas horizontales.
- **Contexto just-in-time:** no precargues el repo; lleva punteros y carga bajo demanda.
  El contexto es finito y se degrada al llenarse (*context rot*).
- **`DEVLOG.md`** es la memoria de trabajo del agente: reléelo tras cada reinicio de
  contexto y actualízalo sobre la marcha. `TASKS.md` es el log del equipo (humanos).
- **Mide** en `docs/METRICS.md`; `retro` sintetiza el periodo desde git + reviews.
- Nada se cierra sin auditoría IA **y** visto bueno humano (control de "gusto").
- **Capas de control, honestas sobre lo que garantiza cada una:**
  - **Disciplina de sesión + git hooks** (`scripts/install-hooks.sh`):
    `pre-commit` = secretos (gitleaks) + lint; `pre-push` = gate de review de **rama**
    (no deja empujar código sin un REVIEW APROBADO ligado al hash del diff
    `base...HEAD`). Los adaptadores por motor (`.claude/hooks/`, `.agents/hooks/`)
    frenan fugas y blindan config. Atajan la *deriva*, no el sabotaje. **No son
    autoridad**: bajo agente cooperativo, la IA puede escribir su propio review.
  - **AUTORIDAD (rompe la autoaprobación):** ramas feature + PR; `main` protegida
    (`scripts/setup-branch-protection.sh`) exige **review de un CODE OWNER** (ver
    `.github/CODEOWNERS`), `require_last_push_approval`, checks de CI y sin bypass de
    admins. La IA escribe el REVIEW pero **no puede aprobar el PR**.
  - **Garantía de repo** (`.github/workflows/ci.yml`): job `quality` (gitleaks +
    `scripts/verify.sh` — ruff, y si existen src/tests: mypy, bandit, module-size,
    lint-imports, pytest con suelo de cobertura — + `verify-agent-harness.sh`) + job
    `audit-trail` que exige
    un review versionado APROBADO **ligado al diff del PR** (mismo objeto que el gate
    local: ambos usan `scripts/lib/scope.sh`).
  - Lógica y "scope" definidos UNA vez en `scripts/lib/` (`checks.sh`, `scope.sh`);
    gate local, auditor y CI certifican el mismo diff. `scripts/doctor.sh` verifica el
    montaje (hook, deps, y los campos de branch protection).
- **`HUMAN.md`** es el canal del owner (peticiones/feedback); se lee al arrancar.
- Estándares de código en `docs/CONVENTIONS.md` (incluye lista negra de seguridad y
  el stack de tooling: Ruff, mypy, bandit, pytest); el auditor los aplica en el Eje 2.
- **Estado, una fuente por cosa (sin duplicar):** `TASKS.md` es la **verdad** del
  estado de tickets; `DEVLOG.md` es scratch del agente (poda lo hecho, no acumules);
  `HUMAN.md` solo input del owner; `docs/METRICS.md` lo **genera** `retro`, no se
  mantiene a mano; `docs/CONTEXT.md` es glosario y nada más.

## Fast path (no todo pasa por el pipeline completo)

El coste del proceso debe ser proporcional al riesgo. Clasifica primero (de `HUMAN.md`)
y elige carril:

- **Trivial** (typo, copy, comentario, bump, docs): edición directa + visto bueno del
  owner. Sin grill/spec/tickets. (Los hooks de seguridad siguen activos; docs ni pasan
  por el gate de review.)
- **Fix acotado** (bug pequeño y bien entendido, causa clara): **sin grill ni spec**.
  Un ticket directo → `tdd` (test que reproduce el bug primero) → auditor → PR. Es la
  vía corta basada en riesgo para lo que ya entiendes.
- **Estándar** (A bug no trivial / B mejora dentro de visión): pipeline desde `grill-me`.
- **Exploratorio** (C cambio de visión, o incertidumbre real de diseño/UX/integración):
  `grill-me` + `prototype` antes de comprometer la spec.

Ante la duda, **sube de carril, no bajes**. Documenta en `TASKS.md` el carril elegido y
por qué. El carril no relaja la autoridad: todo lo que toca código pasa por PR + review.

## Permisos y límites

Definidos en `.claude/settings.json`. Operaciones por fichero (lint, tests concretos)
son automáticas; las de riesgo (instalar paquetes, `git push`, cambios de infra)
requieren aprobación. Los hooks bloquean secretos, borrados destructivos y commits sin
review.

## Portabilidad multi-agente (Claude Code / Codex / Hermes)

Un solo repo vale para los tres motores. Qué consume cada uno:

| Pieza | Claude Code | Codex | Hermes |
|---|---|---|---|
| **AGENTS.md** (proceso, reglas) | sí (nativo) | sí (nativo) | sí (nativo) |
| **Playbooks** (`.claude/skills/*/SKILL.md`) | auto-carga como skills | los lee como docs de referencia | vía `.agents/skills/` (enlazar) |
| **Roles** orquestador/constructor/auditor | subagentes `.claude/agents/` | convención de sesión / subtareas propias | agentes propios |
| **Gate de review** | adaptador `.claude/hooks/` **+ git hook** | **git hook** | adaptador `.agents/hooks/` **+ git hook** |
| **Secretos / protect / lint** | `.claude/hooks/` → lib | git hook + CI | `.agents/hooks/` → lib |
| **CI** (`.github/workflows/`) | sí | sí | sí |

Claves:
- El **proceso** (AGENTS.md) y la **garantía** (git hook + CI) son agnósticos: valen
  para los tres sin cambios. Lo único específico de cada motor son los **adaptadores de
  hooks de sesión**, que solo extraen su input y delegan en `scripts/lib/`. Ojo: los
  matchers de hooks de Claude Code solo casan NOMBRES de herramienta (`"Bash"`; un
  matcher tipo `Bash(git push*)` no dispara nunca), así que el adaptador de review
  detecta él mismo la invocación real de `git push` (tokenización shlex, heredocs
  fuera); su batería vive en `scripts/verify-hook-adapters.sh`.
- **Codex** no tiene sistema de hooks de sesión ni skills: se apoya en AGENTS.md (lo
  lee) + git hook + CI. Eso ya le da el gate completo.
- **Hermes** usa `.agents/` (sus hooks con `$TOOL_INPUT`, sus skills en `.agents/skills/`).
  Los adaptadores están en `.agents/hooks/`; para las skills, enlaza `.agents/skills`
  a los playbooks o deja que Hermes use sus skills globales.
- Tras copiar la plantilla, `sh scripts/bootstrap.sh --owner @owner --remote URL`
  configura el scaffold, hooks, base, remoto, protección y doctor. La definición y
  pruebas de soporte por motor viven en `docs/SUPPORT.md`. El gate local es agnóstico
  del motor; la autoridad del PR vale igual quien construya.

## Créditos

Metodología de las skills adaptada de mattpocock/skills (MIT). Ver `docs/CREDITS.md`.
Hooks y convenciones adaptados de un framework interno previo del equipo
(ver `docs/CREDITS.md`).

## Cómo arrancar un proyecto nuevo

Ver `README.md`.
