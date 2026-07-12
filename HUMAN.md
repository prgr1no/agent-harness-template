# HUMAN — Canal del owner

> Cola de peticiones, cambios y feedback del **owner** hacia el equipo. El agente
> **lee** este fichero al arrancar (lo inyecta `session-start.sh`) y actúa sobre lo
> pendiente, pero **no lo edita** para inventar peticiones: aquí manda el owner.
>
> Formaliza el "check-in humano": en vez de feedback suelto en el chat, queda por
> escrito qué pidió el owner y en qué estado está.

## Cómo se usa

- **Owner:** añade una petición como casilla sin marcar `- [ ]`. Sé concreto.
- **Agente:** al arrancar, revisa las pendientes; conviértelas en trabajo (grill →
  spec → tickets si hace falta). Marca `- [x]` cuando esté hecho y auditado.
- Clasifica cada petición cuando la tomes:
  - **A · Bug** — algo no funciona → atención inmediata.
  - **B · Mejora** — falta algo dentro de la visión → sprint actual.
  - **C · Cambio de visión** — cambia qué es el sistema → requiere re-grilling.

## Peticiones

<!-- Owner: una casilla por petición. Ejemplo:
- [ ] (B) El export a CSV debería incluir la columna de fecha.
-->

_(Sin peticiones.)_

## Feedback / notas del owner

<!-- Comentarios que no son una tarea pero el equipo debe tener en cuenta. -->
