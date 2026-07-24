# DEVLOG — Memoria de trabajo del agente

> Bloc de notas persistente del agente (orquestador y constructor). Se **relee al
> empezar** cada sesión y **tras cada reinicio/compactación de contexto**, y se
> actualiza sobre la marcha. Es memoria externa para tareas largas: sin él, el agente
> "olvida" lo aprendido cuando el contexto se llena y se degrada (context rot).
>
> No confundir con `TASKS.md` (log del equipo, para humanos: decisiones y estado de
> tickets). Aquí van las **notas de trabajo en curso**: qué se está haciendo, qué se
> probó, qué falta, y los punteros para retomar sin releer todo.
>
> **No es fuente de verdad.** El estado de los tickets manda en `TASKS.md`. Esto es
> scratch: poda lo que ya esté hecho (TTL corto), no dejes que crezca ni contradiga a
> `TASKS.md`.

## Cómo usarlo

- **Al empezar / tras reinicio de contexto:** lee este archivo antes que nada.
- **Sobre la marcha:** anota lo que descubres, no lo acumules para el final.
- **Sé conciso:** punteros (rutas, nombres, nº de ticket), no volcados largos.
- Cuando algo deje de ser "en curso" y sea una decisión firme, muévelo a `TASKS.md`
  (o a un ADR si es de arquitectura) y bórralo de aquí.

## Ahora mismo (foco actual)

<!-- El ticket / fase en curso y el siguiente paso concreto. Una o dos líneas. -->

- T-001 (quality gates) en rama `feat/t-001-quality-gates`: ficheros no
  protegidos hechos (pyproject, requirements-dev, verify.sh,
  check_module_sizes.py, quality/, README, TASKS). Pendiente: aplicar patch
  de protegidos (checks.sh, ci.yml, CODEOWNERS, CONVENTIONS, AGENTS — lo
  aplica el owner o sesión con su vouch), auditoría, PR.

## To-do inmediato

<!-- Lista corta de próximos pasos. Marca [x] al hacerlos; poda lo hecho. -->

- [ ]

## Aprendido / probado

<!-- Qué se intentó y qué pasó. Evita repetir callejones sin salida. -->

## Punteros

<!-- Rutas, ramas, enlaces, nº de ticket o issue que hará falta retomar. Carga el
     detalle cuando lo necesites (just-in-time), no lo copies entero aquí. -->
