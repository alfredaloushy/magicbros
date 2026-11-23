#!/usr/bin/env bash
set -euo pipefail
rig_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
rig_godot="${GODOT_BIN:-$HOME/.local/bin/godot}"
if [[ ! -x "$rig_godot" ]]; then
  echo 'Install Godot first: ./projects/art-animation/install-godot.sh' >&2
  exit 1
fi
case "${1:---editor}" in
  --editor) exec "$rig_godot" --editor --audio-driver Dummy --path "$rig_root/godot-rigging" res://reference_mage/reference_mage.tscn ;;
  --play) exec "$rig_godot" --audio-driver Dummy --path "$rig_root/godot-rigging" ;;
  --play-cloth-character) exec "$rig_godot" --audio-driver Dummy --path "$rig_root/godot-rigging" res://character_preview.tscn ;;
  --check-render) exec "$rig_godot" --audio-driver Dummy --path "$rig_root/godot-rigging" --script res://capture_reference_mage.gd ;;
  --check)
    "$rig_godot" --headless --editor --path "$rig_root/godot-rigging" --import --quit
    "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://test_rig.gd
    "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://test_reference_mage.gd
    "$rig_godot" --headless --fixed-fps 120 --path "$rig_root/godot-rigging" --script res://test_cape.gd
    exec "$rig_godot" --headless --fixed-fps 120 --path "$rig_root/godot-rigging" --script res://test_character.gd ;;
  --build-rig) exec "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://build_rig.gd ;;
  --build-cape) exec "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://build_cape.gd ;;
  --build-character) exec "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://build_character.gd ;;
  --build-reference) exec "$rig_godot" --headless --path "$rig_root/godot-rigging" --script res://build_reference_mage.gd ;;
  --cape) exec "$rig_godot" --editor --audio-driver Dummy --path "$rig_root/godot-rigging" res://cape_world.tscn ;;
  --play-cape) exec "$rig_godot" --audio-driver Dummy --path "$rig_root/godot-rigging" res://cape_only.tscn ;;
  *) echo 'Usage: godot.sh [--editor|--play|--play-cloth-character|--cape|--play-cape|--check|--check-render|--build-rig|--build-cape|--build-character|--build-reference]' >&2; exit 2 ;;
esac
