---
name: implement
description: Implementa el trabajo descrito en una spec o en un conjunto de tickets, delegando la construcción en el subagente hermes-builder con disciplina TDD. Cierra con auditoría y commit. Quinta fase del pipeline. Adaptado de mattpocock/skills (MIT).
disable-model-invocation: true
---

# implement

Quinta fase. Aquí se construye, pero **el orquestador no escribe el código de
producto**: delega en el subagente **hermes-builder**.

## Flujo

1. Toma un ticket (rebanada vertical) cuyas dependencias ya estén resueltas —
   trabaja la **frontera**.
2. Invoca al subagente **hermes-builder** (herramienta Agent,
   `subagent_type: "hermes-builder"`) pasándole el ticket completo, la spec y
   `docs/CONTEXT.md`.
3. Hermes construye:
   - Usa **`tdd`** en las **costuras acordadas** en la spec.
   - Ejecuta **typecheck** con frecuencia y ficheros de test sueltos según avanza;
     la **suite completa** una vez al final.
4. **Auditoría (IA)**: el orquestador invoca a **security-auditor** sobre lo entregado
   (revisión de 3 ejes: seguridad, estándares y spec). Si es **RECHAZADO**, el ticket
   vuelve a hermes-builder con los hallazgos.
5. **Check-in humano**: con el **APROBADO** del auditor, presenta al owner un resumen
   corto (qué hace, decisiones tomadas, cómo verlo) y espera su visto bueno. Es el
   control de "gusto": valida que es *lo que quería*, no solo que está bien hecho. Si
   el owner no está, deja el ticket en `pend-review` y sigue con la frontera.
6. **Commit y PR**: se trabaja en una **rama feature**, no en `main`. Con el APROBADO
   del auditor (que commitea `.claude/reviews/REVIEW-*.md` ligado al hash del diff), se
   commitea siguiendo Conventional Commits y se abre un **PR**.
   - El hook local `require-review.sh` bloquea commitear código sin ese review (evita
     deriva). Es disciplina, no autoridad.
   - La **autoridad** es el PR: `main` está protegida (branch protection) y exige
     **review humano aprobado** + los checks de CI (`quality` + `audit-trail`) en verde
     antes de mergear. La IA puede escribir el REVIEW, pero **no puede aprobar el PR**:
     ahí se rompe la autoaprobación.
   - El ticket pasa a `completado` en `TASKS.md` al **mergear**, no al commitear.
7. **Métricas**: registra el resultado del ticket en `docs/METRICS.md` (aprobado a la
   primera o nº de rechazos, retrabajo). Periódicamente, `retro` sintetiza el periodo
   desde git + los reviews. Actualiza `DEVLOG.md` y limpia el contexto antes del
   siguiente ticket.

## Reglas

- Un ticket a la vez por constructor, salvo tickets independientes (sin bloqueo
  mutuo): pueden delegarse en paralelo.
- El orquestador nunca "arregla rápido" el código él mismo; eso rompe la separación
  orquestador/constructor.
- CI en verde en todo momento.
- Toda decisión técnica no trivial que reporte Hermes se registra en `TASKS.md`.

## Salida

Ticket implementado, auditado, commiteado y cerrado. Se repite hasta agotar la lista.
