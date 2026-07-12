# .agents/ — Adaptador para Hermes

Este directorio es el **adaptador del motor Hermes** (NousResearch hermes-agent). El
resto de motores no lo necesitan: Claude Code usa `.claude/`, Codex se apoya en
AGENTS.md + git hook + CI.

## hooks/

Adaptadores finos que Hermes dispara con su interfaz (`$TOOL_INPUT` /
`$TOOL_INPUT_PATH`) y que **delegan en la lógica compartida** de
`../scripts/lib/checks.sh` y `../scripts/require-review.sh`. No duplican lógica.

Regístralos en la config de hooks de tu versión de Hermes (equivalente a lo que en
Claude Code es `.claude/settings.json`). El mapeo es el mismo:

| Evento | Script |
|--------|--------|
| pre-tool Bash | `.agents/hooks/block-secrets.sh` |
| pre-tool Edit/Write | `.agents/hooks/protect-configs.sh` |
| pre-tool `git push` | `.agents/hooks/require-review.sh` |
| post-tool Write | `.agents/hooks/scan-output.sh` |

> **Ojo:** el gate de review es de **rama** (audita el agregado `base...HEAD`), así
> que debe dispararse en el *push*, nunca por commit: en el segundo commit de una
> rama aún no puede existir un review del agregado y bloquearía el flujo multi-commit
> que el harness certifica.

> El gate real (require-review) también corre como **git hook** (`scripts/install-hooks.sh`),
> así que aunque Hermes no dispare su hook de sesión, el commit queda igualmente cubierto.

## skills/

Vacío por defecto. Hermes lee sus skills de `.agents/skills/`. Opciones:
- Enlazar a los playbooks del repo: `ln -s ../.claude/skills .agents/skills` (la ruta
  es relativa al directorio del enlace, `.agents/`; lo hace ya `scripts/bootstrap.sh`).
- O dejar que Hermes use sus skills globales y leer los playbooks del repo como
  referencia desde AGENTS.md.
