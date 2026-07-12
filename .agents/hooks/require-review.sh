#!/bin/sh
# Adaptador Hermes del gate canónico. La lógica (git-based) vive en
# scripts/require-review.sh y es idéntica para los tres motores.
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
exec "$ROOT/scripts/require-review.sh"
