#!/usr/bin/env bash
# Entrypoint canónico de verificación del producto. "Hecho" = esto sale 0.
#
# Diseñado para sobrevivir al template vacío: cada gate se salta con aviso
# hasta que exista el código que vigila (src/, tests/, sección importlinter).
# El CI (job quality) ejecuta este mismo script — una sola fuente de verdad.
#
# Uso:  bash scripts/verify.sh
set -uo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_DIR"
fail=0

echo "== ruff format =="
ruff format --check . || fail=1

echo
echo "== ruff lint (incluye complejidad C901/PLR09xx) =="
ruff check . || fail=1

if [ -d src ]; then
  echo
  echo "== mypy --strict =="
  mypy --strict src || fail=1

  echo
  echo "== bandit =="
  bandit -r src -ll -q || fail=1

  echo
  echo "== module-size ratchet =="
  python3 scripts/check_module_sizes.py || fail=1
else
  echo
  echo "-- sin src/: mypy, bandit y module-size se saltan (se activan solos al crearlo)"
fi

if grep -qE '^\[tool\.importlinter\]' pyproject.toml; then
  echo
  echo "== contratos de imports (capas) =="
  lint-imports || fail=1
else
  echo
  echo "-- [tool.importlinter] comentado: contratos de capas sin activar"
fi

if [ -d tests ]; then
  # La cobertura se aplica UNA vez al final con coverage report (fail_under de
  # pyproject.toml). --cov-fail-under=0 es necesario: pytest-cov hereda
  # fail_under del config y fallaría antes de tiempo.
  echo
  echo "== pytest + cobertura (suelo fail_under de pyproject.toml) =="
  python3 -m coverage erase
  python3 -m pytest -q --cov --cov-fail-under=0 --cov-report= || fail=1
  python3 -m coverage report || fail=1
else
  echo
  echo "-- sin tests/: pytest y cobertura se saltan (se activan solos al crearlo)"
fi

echo
if [ "$fail" -ne 0 ]; then
  echo "VERIFY: FAILED — no des la tarea por hecha."
  exit 1
fi
echo "VERIFY: OK"
