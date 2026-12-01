#!/usr/bin/env bash
set -euo pipefail
spell_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
spell_godot="${GODOT_BIN:-$HOME/.local/bin/godot}"
case "${1:---editor}" in
  --editor) exec "$spell_godot" --editor --audio-driver Dummy --path "$spell_root/godot-spells" res://fireball.tscn ;;
  --play) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" ;;
  --check) exec "$spell_godot" --headless --editor --path "$spell_root/godot-spells" --import --quit ;;
  --capture) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://capture.gd ;;
  --export) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_fireball.gd ;;
  *) echo 'Usage: spell-godot.sh [--editor|--play|--check|--capture|--export]' >&2; exit 2 ;;
esac
