# ADR-0003 · Modelo por rol: Fable orquestador, Sonnet constructor

- **Estado:** aceptada
- **Fecha:** 2026-07-13
- **Decisores:** owner

## Contexto

El pipeline separa dos roles con necesidades muy distintas: el **orquestador**
(Claude, `.claude/agents/orchestrator.md`) interroga, decide alcance, escribe specs
y coordina — trabajo de razonamiento largo y juicio, poco volumen de tokens. El
**constructor** (Hermes o Codex, según el motor) implementa tickets ya cerrados con
TDD — mucho volumen de tokens, decisiones ya tomadas, menos necesidad de la
inteligencia más cara.

Esto es distinto del *advisor tool* de la API que documenta
[ADR-0002](0002-advisor-tool-mapping.md): aquella decisión mapea el patrón
executor/advisor de una única llamada a `/v1/messages` cuando el pipeline se
automatiza vía API. Esta decisión es sobre qué **modelo de Claude Code** ejecuta
cada **subagente** cuando el pipeline corre interactivo (el caso normal de esta
plantilla). Son mecanismos distintos y no hay que confundirlos:

- **Aquí (subagentes de Claude Code):** el campo `model:` en el frontmatter de
  cada agente (`.claude/agents/*.md`) fija qué modelo usa esa sesión/subagente.
  Cualquier modelo de Claude vale — incluido Fable.
- **ADR-0002 (advisor tool de la API):** el `model` del tool `advisor_20260301`
  **solo acepta Opus 4.8 o 4.7** como advisor; Fable no es un advisor válido ahí
  (pares inválidos devuelven 400). Si se automatiza el pipeline vía API con advisor
  tool, el advisor sigue siendo Opus, no Fable — esta ADR no cambia eso.

## Decisión

- **Orquestador → `claude-fable-5`.** Fijado en `.claude/agents/orchestrator.md`
  (`model: claude-fable-5`). Es el rol de mayor apalancamiento: sus decisiones (specs,
  troceo en tickets, criterios de aceptación) determinan todo el trabajo posterior.
  Fable es el modelo más capaz para razonamiento largo y ambigüedad — encaja con el
  perfil del rol.
- **Constructor (Hermes/Codex) → Sonnet.** Fijado en `.claude/agents/hermes-builder.md`
  (`model: claude-sonnet-5`) para el subagente de Claude Code; para los motores
  externos (Hermes, Codex) es una recomendación de configuración (ver
  `docs/SUPPORT.md`), no algo que este repo pueda forzar. El constructor ejecuta
  trabajo ya especificado con TDD — no necesita el modelo más caro, y correr en
  Sonnet mantiene el coste del grueso del trabajo (el de mayor volumen de tokens)
  bajo control.
- **security-auditor** no se fija explícitamente: hereda el modelo de la sesión que
  lo invoca. Fuera del alcance de esta decisión.

## Consecuencias

- **Positivas:** el coste se concentra donde aporta — razonamiento caro en el rol
  que decide (poco volumen), ejecución barata en el rol que produce (mucho volumen).
  Coherente con el patrón ya documentado en ADR-0002 (executor barato / advisor caro),
  aplicado ahora también a la elección de modelo de los subagentes.
- **Negativas / coste:** Fable es sustancialmente más caro por token que Opus/Sonnet
  ($10/$50 por MTok de entrada/salida). Un pipeline con mucha interacción del
  orquestador (muchas rondas de `grill-me`) paga esa diferencia. Quien adopte la
  plantilla y prefiera un coste más predecible puede cambiar el `model:` del
  orquestador a Opus sin tocar nada más del pipeline.
- **Reversibilidad:** trivial — es un campo de frontmatter por agente. Cambiar de
  modelo no toca el pipeline, los hooks ni el harness.

## Alternativas descartadas

- **Mismo modelo para ambos roles** — más simple, pero desperdicia coste en el
  constructor (mucho volumen, poca necesidad de razonamiento profundo) o infra-
  dota al orquestador (decisiones caras con un modelo más barato).
- **Fable también como advisor en el patrón de ADR-0002** — no es una alternativa
  válida: la API rechaza ese par con 400. Documentado aquí para que no se reintente.
