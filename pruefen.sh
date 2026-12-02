#!/usr/bin/env bash
# Prüfung dieses Repos (Werkzeugkasten KONVENTIONEN.md, „Prüfen und Workflows“), lokal und im Workflow „Prüfen“.
# Kleine Grundprüfung ohne Pakete; schnell und voll prüfen dasselbe:
#   Steckbrief .werkbank/projekt.json (Pflichtfelder), JSON gültig, Shell-Skripte (bash -n), Python übersetzbar.
# Aufruf: ./pruefen.sh [schnell|voll]   (Standard voll; unbekannte Angabe: Rückgabe 2)
set -euo pipefail
cd "$(dirname "$0")"
stufe="${1:-voll}"
case "$stufe" in
  schnell|voll) ;;
  *) echo "Unbekannte Stufe „$stufe“ (schnell oder voll)" >&2; exit 2 ;;
esac

python3 - <<'PY'
import json, sys
d = json.load(open(".werkbank/projekt.json", encoding="utf-8"))
fehlt = [f for f in ("name", "art") if not d.get(f)] + ([] if (d.get("zweige") or {}).get("haupt") else ["zweige.haupt"])
if fehlt:
    sys.exit("✗ Steckbrief: " + ", ".join(fehlt) + " fehlt")
print("✓ Steckbrief")
PY

fehler=0
while IFS= read -r -d '' f; do
  python3 -m json.tool "$f" >/dev/null 2>&1 || { echo "✗ JSON: $f"; fehler=1; }
done < <(git ls-files -z -- '*.json')
while IFS= read -r -d '' f; do
  bash -n "$f" || { echo "✗ Shell: $f"; fehler=1; }
done < <(git ls-files -z -- '*.sh')
git ls-files -z -- '*.py' | python3 -c '
import ast, sys
bad = 0
for f in filter(None, sys.stdin.read().split("\0")):
    try:
        ast.parse(open(f, "rb").read(), f)
    except SyntaxError as e:
        print(f"✗ Python: {f}: {e}"); bad = 1
sys.exit(bad)' || fehler=1

[ "$fehler" = 0 ] && echo "✓ JSON, Shell, Python ($stufe)" || { echo "✗ Prüfung rot"; exit 1; }
