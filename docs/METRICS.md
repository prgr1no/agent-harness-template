# METRICS — ¿funciona el harness?

> Sin medir, "el método va bien" es fe. Aquí registramos unos pocos números por
> proyecto para saber si el flujo mejora con el tiempo o si algo se está torciendo.
> Pocas métricas, honestas. **Las genera la skill `retro`** desde git + los reviews;
> el owner solo añade anotaciones a mano. (Una única fuente, sin duplicar.)

## Qué medimos y por qué

| Métrica | Qué cuenta | Qué señala |
|---|---|---|
| **Aprobado a la primera** | % de tickets que el auditor aprueba sin rechazo | Calidad del constructor y claridad de los tickets. Baja → specs/tickets flojos. |
| **Rechazos por ticket** | Nº de veces que un ticket vuelve del auditor | Retrabajo. Alto → algo aguas arriba (grill/spec) falla. |
| **Rechazos por eje** | Seguridad / Estándares / Spec | Dónde falla: si domina "Spec", el grilling no cerró bien. |
| **Prototipos lanzados** | Cuántas dudas de diseño necesitaron prototipo | Salud del grilling. Muchos → se está especificando sin entender. |
| **Regenerar desde cero** | Veces que se tira un ticket entero y se rehace | La métrica reina del sector: SDD busca ~10× menos que el prompting ad-hoc. |
| **Tiempo humano** | Horas de persona por feature (aprox.) | El objetivo real: menos horas humanas por resultado. |

## Cómo se usa

- **Lo genera `retro`** desde git + `.claude/reviews/`, no se mantiene a mano. La
  tabla de abajo es el volcado que produce; edítala a mano solo para anotaciones.
- Revisa la tabla cada pocas features. Si "aprobado a la primera" sube y "regenerar
  desde cero" baja, el harness está mejorando. Si no, ajusta la fase que los datos
  señalen (casi siempre, más grilling).

## Registro (rellenar por proyecto)

| Ticket | Aprobado 1ª | Rechazos (ejes) | ¿Prototipo? | ¿Regenerado? | Notas |
|--------|-------------|-----------------|-------------|--------------|-------|
| _T-001_ | | | | | |

## Resumen del proyecto

- Aprobado a la primera: _%_
- Rechazos medios por ticket: __
- Regeneraciones desde cero: __
- Tendencia: _(mejora / estable / empeora)_
