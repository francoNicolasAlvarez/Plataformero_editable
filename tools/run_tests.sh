#!/usr/bin/env bash
# Ejecuta la suite de smoke tests en Linux/macOS (y en la integración continua).
# Uso: GODOT=/ruta/a/godot tools/run_tests.sh [filtro]   (filtro por defecto: *)
# Cada test se ejecuta una vez; si falla se reintenta una vez (los tests de
# tiempos pueden fallar en máquinas lentas) y se marca INTERMITENTE si pasa.
set -u
GODOT="${GODOT:-godot}"
FILTER="${1:-*}"
cd "$(dirname "$0")/.."
fails=0
total=0
flaky=0
for test in tests/${FILTER}.gd; do
  [ -f "$test" ] || continue
  total=$((total + 1))
  name="$(basename "$test")"
  if timeout 400 "$GODOT" --headless --path . --script "res://tests/$name" > /tmp/test_out.txt 2>&1; then
    echo "OK    $name"
  elif timeout 400 "$GODOT" --headless --path . --script "res://tests/$name" > /tmp/test_out.txt 2>&1; then
    echo "INTERMITENTE $name"
    flaky=$((flaky + 1))
  else
    echo "FAIL  $name"
    grep -E "FALLO|SCRIPT ERROR|Parse Error" /tmp/test_out.txt | head -20 | sed 's/^/      /'
    fails=$((fails + 1))
  fi
done
echo "tests=$total fails=$fails intermitentes=$flaky"
[ "$fails" -eq 0 ]
