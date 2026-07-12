# ADR-0001 · Registrar decisiones de arquitectura como ADRs

- **Estado:** aceptada
- **Fecha:** 2026-07-11
- **Decisores:** orchestrator / owner

## Contexto

El pipeline (`grill-with-docs`) genera decisiones de arquitectura que condicionan
la construcción. Sin un registro, esas decisiones se pierden entre sesiones y el
equipo (orquestador, constructor, auditor) reabre debates ya cerrados.

## Decisión

Toda decisión de arquitectura relevante se registra como un ADR numerado en
`docs/adr/`, usando `docs/adr/template.md`. La numeración es incremental y no se
reutiliza. Un ADR reemplazado no se borra: se marca como "reemplazada por ADR-XXXX".

## Consecuencias

- **Positivas:** memoria de decisiones auditable; onboarding y handoffs más rápidos.
- **Coste:** disciplina de escribir el ADR en el momento, no "después".
- **Reversibilidad:** trivial; es documentación.

## Alternativas descartadas

- **Solo en TASKS.md** — se mezcla con el log operativo y se pierde la trazabilidad
  de la decisión concreta.
- **No documentar** — reabre debates cerrados; descartada.
