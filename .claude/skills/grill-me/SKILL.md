---
name: grill-me
description: Interrogatorio implacable para afilar un plan o diseño antes de construir. Primera fase del pipeline. Dispara una sesión de grilling. Adaptado de mattpocock/skills (MIT).
disable-model-invocation: true
---

# grill-me

Primera fase del pipeline. Sirve para **eliminar la desalineación** antes de gastar
un minuto en spec o código.

## Qué hace

Lanza una sesión de **`grilling`**: entrevista al owner una pregunta cada vez, con
respuesta recomendada en cada una, buscando los hechos en el código y poniéndole
solo las decisiones.

No sales de esta fase con ramas de decisión abiertas ni con un "ya lo iremos viendo".

## Salida

Entendimiento cerrado, listo para `grill-with-docs`. Decisiones anotadas en `TASKS.md`.
