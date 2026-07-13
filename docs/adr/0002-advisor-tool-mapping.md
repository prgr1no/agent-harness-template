# ADR-0002 · Mapear orquestador/constructor al advisor tool de la API

- **Estado:** propuesta
- **Fecha:** 2026-07-11
- **Decisores:** orchestrator / owner

> Esta ADR es sobre el **advisor tool de la API** (una llamada, executor + advisor):
> el `model` del advisor solo acepta Opus 4.8/4.7, nunca Fable (par inválido → 400).
> Para qué modelo usa cada **subagente de Claude Code** en el pipeline interactivo
> (Fable orquestador, Sonnet constructor), ver
> [ADR-0003](0003-model-per-role.md) — es una decisión distinta, no la contradice.

## Contexto

Nuestro modelo de trabajo (Claude orquesta y dirige; Hermes construye) es, a nivel
de **agentes**, lo mismo que Anthropic ofrece a nivel de **modelo** con el
[advisor tool](https://platform.claude.com/docs/en/agents-and-tools/tool-use/advisor-tool)
(beta, header `advisor-tool-2026-03-01`):

- Un **executor** rápido y barato hace el grueso de la generación.
- Un **advisor** más inteligente lee toda la transcripción a mitad de generación y
  devuelve un plan o una corrección de rumbo; el executor continúa ya informado.
- Se obtiene calidad cercana a "advisor en solitario" pagando la mayor parte de los
  tokens a tarifa de executor.

Correspondencia con nuestro pipeline:

| Nuestro rol | Advisor tool | Modelo sugerido |
|-------------|--------------|-----------------|
| Orquestador (dirige, planifica) | **advisor** | Opus 4.8 / 4.7 (únicos advisors válidos) |
| Hermes (construye) | **executor** | Sonnet / Haiku |

## Decisión

Se documenta el advisor tool como **opción de implementación a nivel de modelo**
para cuando el flujo se ejecute vía API (no en Claude Code interactivo). En Claude
Code, orquestador y constructor siguen siendo **subagentes** (`.claude/agents/`);
el advisor tool es la vía equivalente cuando se automatiza contra `/v1/messages`.

Config de referencia (una llamada, sin round-trips extra):

```json
{
  "model": "claude-sonnet-5",
  "tools": [
    { "type": "advisor_20260301", "name": "advisor", "model": "claude-opus-4-8" }
  ]
}
```

Notas operativas relevantes:
- El executor decide **cuándo** consultar al advisor; el `input` va vacío (el servidor
  arma el contexto con la transcripción completa).
- `max_uses` limita consultas por request; el resultado llega como bloque
  `advisor_tool_result` en texto legible. La API solo acepta Opus 4.8/4.7 como
  advisor (con executor Opus 4.8, solo Opus 4.8); pares inválidos devuelven 400.
- Los tokens del advisor se facturan aparte, a su tarifa, en `usage.iterations[]`.
- No encaja en Q&A de un turno; sí en cargas agénticas largas (justo lo nuestro).

## Consecuencias

- **Positivas:** calidad de planificación alta a coste de executor; el mismo patrón
  mental (dirige / construye) sirve para Claude Code y para la API.
- **Coste:** es beta; requiere el header y round-trip verbatim de los bloques
  `advisor_tool_result` en multi-turno.
- **Reversibilidad:** trivial; se quita el tool del array `tools` (y se limpian los
  bloques `advisor_tool_result` del historial para evitar `400`).

## Alternativas descartadas

- **Subir el executor a un modelo grande** — más caro para todos los turnos, incluidos
  los mecánicos.
- **Advisor en cada turno** — desperdicia consultas en tareas triviales; el executor
  debe consultar solo ante decisiones no obvias.
