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
  --impact) exec "$spell_godot" --editor --audio-driver Dummy --path "$spell_root/godot-spells" res://fireball_impact.tscn ;;
  --play-impact) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" res://impact_workshop.tscn ;;
  --export-impact) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_impact.gd ;;
  --capture-impact) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://capture_impact.gd ;;
  --clash) exec "$spell_godot" --editor --audio-driver Dummy --path "$spell_root/godot-spells" res://fireball_clash.tscn ;;
  --play-clash) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" res://clash_workshop.tscn ;;
  --export-clash) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_impact.gd -- --clash ;;
  --capture-clash) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://capture_clash.gd ;;
  --launch) exec "$spell_godot" --editor --audio-driver Dummy --path "$spell_root/godot-spells" res://fireball_launch.tscn ;;
  --play-launch) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" res://launch_workshop.tscn ;;
  --export-launch) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_impact.gd -- --launch ;;
  --export-ready) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_impact.gd -- --ready ;;
  --capture-launch) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://capture_launch.gd ;;
  --gust) exec "$spell_godot" --editor --audio-driver Dummy --path "$spell_root/godot-spells" res://gust_burst.tscn ;;
  --play-gust) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" res://gust_workshop.tscn ;;
  --export-gust) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://export_impact.gd -- --gust ;;
  --capture-gust) exec "$spell_godot" --audio-driver Dummy --path "$spell_root/godot-spells" --script res://capture_gust.gd ;;
  *) echo 'Usage: spell-godot.sh [--editor|--play|--check|--capture|--export|--impact|--play-impact|--export-impact|--capture-impact|--clash|--play-clash|--export-clash|--capture-clash|--launch|--play-launch|--export-launch|--export-ready|--capture-launch|--gust|--play-gust|--export-gust|--capture-gust]' >&2; exit 2 ;;
esac
