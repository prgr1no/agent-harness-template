# CONVENTIONS — Convenciones de código

> Revisado con el owner el 2026-07-11. Fuente única y AUTOCONTENIDA de estándares
> del proyecto (adaptada de un framework interno previo; ver `docs/CREDITS.md`). El auditor
> (`security-auditor`) lee este fichero como fuente de estándares (Eje 2). Es config
> de framework: lo protege `protect-configs.sh`, solo el owner lo modifica.
>
> **Sobre los tamaños:** desde T-001 tienen **suelo mecánico** (lo obliga el tooling:
> ruff `C901`≤10 y `PLR0915`≤40 statements por función; ficheros ≤200 líneas vía
> `scripts/check_module_sizes.py` con baseline-ratchet en `quality/`). Por encima de
> ese suelo siguen siendo **disparador de revisión**: el auditor pide justificación o
> refactor, y a veces "se justifica" es la respuesta honesta (un dispatcher, un
> builder). Excepciones puntuales: `# noqa` visible y justificado en el propio PR.

## Tooling (lo obligan las herramientas, no la revisión)

Estándar 2026: las reglas mecánicas viven en el tooling, no en prosa. **Lo que una
herramienta ya obliga NO se vuelve a discutir en la auditoría** — el auditor se centra
en lo que requiere juicio. Stack:

- **Ruff** — formato + lint (sustituye a black, isort, flake8, pylint, pyupgrade):
  `ruff format` y `ruff check --fix`. Incluye complejidad (`C90`, `PLR09xx`).
- **import-linter** — contratos de dirección de dependencias entre capas
  (sección `[tool.importlinter]` de `pyproject.toml`; descomentar al fijar el layout).
- **coverage** — suelo de cobertura `fail_under = 80` (pyproject); lo aplica
  `scripts/verify.sh` al final de la suite.
- **check_module_sizes.py** — ratchet de tamaño de módulos (límite 200; la baseline
  `quality/module_size_baseline.json` solo puede encoger).
- **mypy --strict** — tipos entre módulos.
- **bandit** — escaneo de seguridad estático (`bandit -r src/`); cubre automáticamente
  buena parte de la lista negra de abajo.
- **pytest** — tests (ver skill `tdd`).

CI / pre-commit: `ruff format` → `ruff check` → `mypy --strict` → `bandit -r src/` →
`pytest`. El hook `enforce-lint.sh` ya corre Ruff al escribir ficheros.

## Python

Un snippet vale más que tres párrafos. Este cumple todas las reglas:

```python
import logging
from pathlib import Path

logger = logging.getLogger(__name__)


def load_config(path: Path) -> dict[str, str]:
    """Lee un fichero de config y devuelve sus pares clave/valor.

    Args:
        path: Ruta al fichero de configuración.
    Returns:
        Diccionario con la configuración.
    Raises:
        FileNotFoundError: si la ruta no existe.
    """
    if not path.exists():
        raise FileNotFoundError(f"No existe: {path}")
    return _parse(path)
```

Reglas:

- Type hints en TODAS las funciones públicas: `def func(name: str) -> dict:`
- Docstrings estilo Google en funciones públicas.
- `pathlib.Path`, no `os.path`.
- `logging`, nunca `print()` en producción.
- f-strings siempre (ni `%` ni `.format()`).
- Excepciones específicas con contexto; nunca `except Exception` sin loguear y re-lanzar.
- Compatibilidad Python 3.10+.
- Funciones ≤ 40 líneas y ficheros ≤ 200 líneas (suelo mecánico + disparador de revisión, ver cabecera).

## Lista negra de seguridad (todos los lenguajes)

### Ejecución de código
**NUNCA:** `eval()`, `exec()`, `subprocess(shell=True)` con variables,
`os.system()`, `except: pass`.

### Deserialización insegura
**NUNCA:** `pickle.loads()` / `marshal.loads()` de fuente no confiable;
`yaml.load()` sin `SafeLoader` (usa `yaml.safe_load()`). Permiten construir objetos
arbitrarios = ejecución de código.

### Cripto y aleatoriedad
**NUNCA:** `md5`/`sha1` para contraseñas (usa `bcrypt`/`argon2`); el módulo `random`
para tokens o secretos (usa `secrets`); cifrado DES o modo ECB.

### Red y validación
- `verify=False` en peticiones TLS: prohibido.
- Llamadas HTTP **siempre con `timeout`** (sin él, cuelgues/DoS).
- **No** uses `assert` para validar input en producción (se elimina con `python -O`);
  valida con una comprobación explícita que lance una excepción.

### Datos y secretos
- Todo input externo (formularios, API, archivos) validado antes de procesarse.
- En BD: **siempre parámetros preparados**, nunca f-strings ni concatenación de
  strings en la query; conexiones con context managers; credenciales desde variables
  de entorno. (La regla "f-strings siempre" de arriba es para **formatear texto**; en
  SQL manda esta, sin excepción.)
- **Logs sin datos sensibles:** nunca loguear emails, contraseñas, tokens ni PII.
- **NUNCA commitear:** contraseñas, tokens, API keys, IDs/IPs reales de tenant.

### Node.js (equivalentes)
**NUNCA:** `eval()`; `child_process.exec()` con input de usuario (usa `execFile` con
args); `require()` dinámico con ruta variable; `rejectUnauthorized: false` (el
`verify=False` de Node); `Math.random()` para tokens/secretos (usa `crypto`).

### Higiene
- Nada de supresiones ciegas: `# nosec` / `# noqa` **solo** con código concreto y una
  razón en el mismo comentario (`# noqa: E501 — URL larga inevitable`), nunca a secas.

## Naming

- Python: `snake_case` (vars/funcs), `PascalCase` (clases).
- Node.js: `camelCase` (vars/funcs), `PascalCase` (clases).
- PowerShell: `$PascalCase` (vars), `Verbo-Nombre` (funcs).
- Nombres descriptivos en inglés, sin abreviaciones crípticas.

## Estructura

- Un archivo, una responsabilidad.
- Sin lógica de negocio en capas de presentación.
- Sin imports circulares; dependencias en una sola dirección.
- Sin magic numbers (constantes nombradas en mayúsculas).
- Sin duplicación (si se repite dos veces, se extrae).

## Commits

- Conventional Commits: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `security`.
  - `security`: corrección o endurecimiento de seguridad (parches CVE, validación,
    secretos).
- Formato `type(scope): description`, en inglés e imperativo.
- Commits atómicos: un commit por cambio lógico.
- Nunca commitear: `.env`, `data/`, `logs/`, `.venv/`, `__pycache__/`.
- **Mantenimiento:** actualiza estas convenciones en el mismo PR que cambia la regla;
  audita el fichero cada trimestre. Una convención obsoleta es peor que ninguna.

## Docker

- Imágenes base con versión fija (no `:latest`); un proceso por contenedor.
- Variables sensibles vía `--env-file`/secrets, nunca en el Dockerfile ni la imagen.

## Gotchas

<!-- Rellenar con fallos reales según aparezcan. Una línea por gotcha. -->
