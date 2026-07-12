---
name: grill-with-docs
description: Combina una sesión de grilling con modelado de dominio. Interroga al owner y, a la vez, produce artefactos de documentación: el glosario de dominio en docs/CONTEXT.md y los ADRs en docs/adr/. Segunda fase del pipeline. Adaptado de mattpocock/skills (MIT).
disable-model-invocation: true
---

# grill-with-docs

Segunda fase. Combina el interrogatorio con el **modelado de dominio**: mientras
cierras el entendimiento, dejas por escrito el lenguaje y las decisiones para que
las próximas sesiones no repitan el contexto.

## Qué hace

1. Lanza una sesión de **`grilling`** (una pregunta cada vez, respuesta recomendada,
   hechos del código, decisiones al owner).
2. En paralelo, **modela el dominio**:
   - Cada concepto nuevo que aparece se define en `docs/CONTEXT.md` con nombre
     canónico único y una definición corta (qué es y qué NO es).
   - Si un término se usa con dos significados, se unifica ahí.
3. Cada **decisión de arquitectura** que condiciona la construcción se registra como
   un **ADR** en `docs/adr/` usando `docs/adr/template.md`.

## Por qué existe

Resuelve la **verbosidad**: sin lenguaje común, cada sesión reexplica el dominio.
`docs/CONTEXT.md` + los ADRs son la memoria compartida entre orquestador,
constructor y auditor.

## Salida

`docs/CONTEXT.md` actualizado, ADRs nuevos, y entrada en `TASKS.md`. Listo para `to-spec`.
