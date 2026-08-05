# TASKS — Log del equipo

> Log vivo del proyecto. El orquestador registra aquí decisiones, handoffs y el
> estado de cada ticket. Un ticket no pasa a `completado` sin aprobación de
> security-auditor.

## Estado del pipeline

| Fase | Skill | Estado |
|------|-------|--------|
| 1. Entender | `grill-me` | ⬜ pendiente |
| 2. Alinear dominio | `grill-with-docs` | ⬜ pendiente |
| 2b. Prototipar (opcional) | `prototype` | ⬜ n/a |
| 3. Especificar | `to-spec` | ⬜ pendiente |
| 4. Trocear | `to-tickets` | ⬜ pendiente |
| 5. Construir | `implement` → hermes-builder | ⬜ pendiente |
| 6. Auditar (IA) | security-auditor | ⬜ pendiente |
| 7. Review humano | owner | ⬜ pendiente |

## Tickets

<!-- Formato:
### T-001 · <título imperativo>
- Estado: abierto | en curso | en auditoría | pend-review | completado | rechazado
- Depende de: (ninguno | T-000)
- Constructor: hermes-builder
- Veredicto auditor: (pendiente | APROBADO | RECHAZADO + hallazgos)
- Visto bueno owner: (pendiente | OK)
-->

### T-001 · Añadir quality gates medibles al toolchain Python por defecto
- Estado: completado (PR #3, squash-merge 2026-08-05)
- Depende de: ninguno
- Constructor: claude (orquestador; port del QG-1 de easm-platform)
- Veredicto auditor: APROBADO (2ª pasada; la 1ª RECHAZADO por CVE en pytest
  8.3.3 → subido a 9.0.3 + paso pip-audit en CI; ver REVIEW-T-001.md)
- Visto bueno owner: OK (merge autorizado explícitamente con --admin: PR de
  identidad única — GitHub no permite aprobar el propio PR; checks verdes y
  review IA ligado al hash como rastro)
- Alcance: `pyproject.toml` con ruff C901/PLR09xx (complejidad ≤10, ≤40
  statements/función), suelo de cobertura 80, contratos import-linter de
  ejemplo (comentados); `requirements-dev.txt` pineado (elimina el
  `pip install` sin versión del CI); `scripts/verify.sh` nuevo (entrypoint
  único con guardas `if [ -d src ]` — cada gate se activa al existir el
  código); `scripts/check_module_sizes.py` (ratchet, límite 200, baseline
  `quality/module_size_baseline.json` que solo encoge); CI job `quality`
  pasa a ejecutar `scripts/verify.sh`; los dos scripts nuevos entran en
  `protect_check` + CODEOWNERS. Inspiración: layered guardrails de
  Robert Martin para código de IA (indicadores, no lectura línea a línea).
- Nota (hunks de owner): `scripts/lib/checks.sh`, `.github/workflows/ci.yml`,
  `.github/CODEOWNERS`, `docs/CONVENTIONS.md` y `AGENTS.md` son ficheros
  protegidos (`protect-configs.sh`) — sus cambios van en un patch preparado
  que aplica el owner (o esta sesión con vouch explícito del owner).

## Log de decisiones

<!-- Cada entrada: fecha · fase · decisión · razonamiento. Las de arquitectura
     van además como ADR en docs/adr/. -->

- 2026-07-24 · T-001 · Umbrales: complejidad 10, statements 40, módulos 200,
  cobertura 80 (greenfield; easm usa 70 sobre base heredada). Ratchet en vez de
  refactor: la baseline de tamaños solo puede encoger y `--update` nunca sube.
  La baseline vive en `quality/` (no en `scripts/`) para que cualquier agente
  pueda encogerla aunque el script del gate sea owner-protected. El CI ejecuta
  `scripts/verify.sh` en vez de duplicar pasos: una sola fuente de verdad.
