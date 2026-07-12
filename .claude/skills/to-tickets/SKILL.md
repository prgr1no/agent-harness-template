---
name: to-tickets
description: Descompone la spec en tickets de rebanada vertical (tracer bullets) con aristas de bloqueo explícitas, listos para delegar al constructor. Cada ticket cruza todas las capas de punta a punta. Cuarta fase del pipeline. Adaptado de mattpocock/skills (MIT).
disable-model-invocation: true
---

# to-tickets

Cuarta fase. Partes la spec en **rebanadas verticales** (tracer bullets) que el
constructor pueda ejecutar de una en una.

## Principio central: rebanada vertical, no horizontal

> Cada rebanada corta un camino **estrecho pero COMPLETO** a través de todas las
> capas (esquema, API, UI, tests) — vertical, **NO** una rebanada horizontal de una
> sola capa.

Cada ticket:
- Cruza el sistema de punta a punta y **deja algo que funciona y se puede probar**.
- Está **dimensionado para un solo contexto** (una sesión del constructor).
- Tiene **criterios de aceptación** propios, comprobables con tests en las costuras
  acordadas en la spec.

## Proceso

1. **Reúne el contexto** de la spec (`docs/spec-<feature>.md`) y `docs/CONTEXT.md`.
2. **Explora el código** para conocer el estado actual y el vocabulario. Busca
   oportunidades de **prefactor** que faciliten la implementación:
   *"make the change easy, then make the easy change"*. El prefactor va primero.
3. **Dibuja las rebanadas verticales**: cada una, un camino completo por todas las
   capas, **demostrable o verificable por sí sola** y dimensionada para un contexto fresco.
4. **Pregunta al owner** sobre granularidad y aristas de bloqueo antes de publicar.
5. **Publica los tickets** en `TASKS.md` (o `docs/tickets/`) en orden de dependencia,
   con relaciones "bloqueado por" explícitas.

## Refactors amplios: expand–contract

Para cambios que tocan muchos sitios, no hagas un big-bang. Patrón expand–contract:
1. **Expand**: añade la forma nueva **junto a** la vieja.
2. **Migrate**: mueve los puntos de uso por lotes.
3. **Contract**: elimina la forma vieja cuando ya no se usa.

Mantén CI en verde en todo momento trabajando la **frontera** (tickets cuyos
bloqueantes ya están hechos).

## Formato de ticket

```
### T-001 · <título imperativo>
- Bloqueado por: (ninguno | T-000)
- Comportamiento de punta a punta: qué cruza y qué queda funcionando.
- Criterios de aceptación:
  - [ ] ...
- Costura(s) de test: (de la spec)
- Referencias: spec §X, CONTEXT.md
```

## Reglas

- Ordena por dependencias, no por comodidad.
- Ningún ticket "cajón de sastre" ni rebanada horizontal. Si no sabes trocearlo en
  vertical, la spec no está lista: vuelve a `to-spec`.

## Salida

Lista ordenada de rebanadas verticales. El orquestador trabaja la frontera **un
ticket a la vez** con `implement`, **limpiando el contexto entre tickets**.
