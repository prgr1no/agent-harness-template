# Soporte de motores

"Soportado" significa que el motor completa el flujo y que Git/CI aplica las mismas
garantías. No significa que todos tengan la misma ergonomía.

| Motor | Enforcement | Integración | Nivel |
|---|---|---|---|
| Claude Code | Hooks de sesión + Git + CI | Nativa en .claude/ | Primera clase |
| Codex | Git + CI | AGENTS.md y subtareas | Primera clase con menor automatización |
| Hermes | Hooks .agents/ + Git + CI | AGENTS.md y playbooks enlazados | Soportado, sujeto a smoke E2E |
| ChatGPT sin herramientas | Ninguno | Solo asesoramiento | No soportado como ejecutor |

## Criterio de aceptación

Un motor está verde cuando scripts/smoke-test-engine.sh demuestra en un repositorio
temporal: lectura de AGENTS.md, fix con test, commits limpios, REVIEW versionado ligado
al agregado y aceptación por gate local y audit-trail.

La paridad exigida es de resultado y enforcement, no de mecanismos internos.

## Verificación

- Todos: sh scripts/smoke-test-all-engines.sh
- Uno: sh scripts/smoke-test-engine.sh codex
- PR real: sh scripts/verify-github-flow.sh

SKIP no equivale a soporte verificado: indica cliente o autenticación ausente.
