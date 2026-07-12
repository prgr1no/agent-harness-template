---
name: to-spec
description: Convierte la conversación ya cerrada (grill-me/grill-with-docs) en una spec verificable. No entrevista: sintetiza lo ya hablado. Define las costuras (seams) de test. Tercera fase del pipeline. Adaptado de mattpocock/skills (MIT).
disable-model-invocation: true
---

# to-spec

Tercera fase. Sintetiza lo ya hablado en una **spec verificable**. **No vuelvas a
entrevistar** (eso lo hizo el grilling): aquí solo se sintetiza.

## Proceso

1. **Explora el repo** para entender el estado actual, si no lo has hecho ya. Usa
   el vocabulario del glosario (`docs/CONTEXT.md`) en toda la spec y respeta los
   ADRs de la zona que tocas.
2. **Define las costuras (seams)** por las que se probará la feature. Un *seam* es
   el límite público más alto donde puedes observar comportamiento sin mirar las
   tripas. Reglas:
   - Prefiere costuras **existentes** a crear nuevas.
   - Usa la costura **más alta** posible.
   - Cuantas menos costuras, mejor: el número ideal es **una**.
   - Confirma con el owner que esas costuras encajan con lo que espera.
3. **Escribe la spec** con el template de abajo y guárdala en `docs/spec-<feature>.md`.
   Registra el hito en `TASKS.md`.

## Template de spec

```markdown
## Problema
El problema que tiene el usuario, desde SU perspectiva.

## Solución
La solución al problema, desde la perspectiva del usuario.

## Historias de usuario
Lista numerada, larga y exhaustiva. Formato:
1. Como <actor>, quiero <funcionalidad>, para <beneficio>.

## Decisiones de implementación
- Módulos que se construyen/modifican y sus interfaces.
- Aclaraciones técnicas, decisiones de arquitectura, cambios de esquema,
  contratos de API, interacciones concretas.
- NO incluir rutas de ficheros ni snippets de código (se quedan obsoletos rápido).
  Excepción: si un prototipo produjo un fragmento que codifica una decisión mejor
  que la prosa (máquina de estados, esquema, tipo), inclúyelo recortado a lo esencial.

## Decisiones de testing
- Qué hace bueno a un test: probar comportamiento externo, no detalles internos.
- Qué módulos se prueban y en qué costuras.
- Arte previo: tests similares que ya existen en el código.

## Fuera de alcance
Lo que explícitamente NO entra.

## Notas
Cualquier nota adicional.
```

## Reglas

- Si al escribir descubres una rama de decisión abierta, **vuelve a `grill-me`**.
  No la rellenes con una suposición.
- Sin detalles de implementación: la spec dice QUÉ, no CÓMO.

## Salida

Spec verificable en `docs/`, con costuras acordadas. Lista para `to-tickets`.
