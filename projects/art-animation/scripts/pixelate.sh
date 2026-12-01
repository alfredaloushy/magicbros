#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/../../.." && pwd)
pixelate_dir="$repo_root/.cache/pixelate"
pixelate_revision=e8525a28dd6da71fc21aed47d82f9737e5f16fe4
action=${1:-serve}

case "$action" in
  setup|serve|trial|check) ;;
  *) echo "Usage: $0 {setup|serve|trial|check}" >&2; exit 2 ;;
esac

required_tool=pnpm
[[ "$action" == trial ]] && required_tool=ffmpeg
if ! command -v node >/dev/null || ! command -v "$required_tool" >/dev/null; then
  if command -v nix-shell >/dev/null; then
    export PIXELATE_RUNNER="$script_dir/pixelate.sh" PIXELATE_ACTION="$action"
    exec nix-shell -p nodejs_22 pnpm ffmpeg --run 'exec bash "$PIXELATE_RUNNER" "$PIXELATE_ACTION"'
  fi
  echo "Pixelate requires Node.js 22.6+ and $required_tool (or Nix)." >&2
  exit 1
fi

if [[ "$action" == setup ]]; then
  mkdir -p "$repo_root/.cache"
  if [[ ! -d "$pixelate_dir/.git" ]]; then
    git clone --no-checkout https://github.com/nickpeanutai/pixelate.git "$pixelate_dir"
    git -C "$pixelate_dir" checkout --detach "$pixelate_revision"
  fi
fi

if [[ ! -d "$pixelate_dir/.git" ]]; then
  echo "Run $0 setup first." >&2
  exit 1
fi
if [[ $(git -C "$pixelate_dir" rev-parse HEAD) != "$pixelate_revision" ]]; then
  echo "Pixelate checkout differs from pinned revision $pixelate_revision; preserve/review it before continuing." >&2
  exit 1
fi

cd -- "$pixelate_dir"
case "$action" in
  setup) pnpm install --frozen-lockfile --store-dir "$repo_root/.cache/pnpm-store" ;;
  serve) exec pnpm dev --host 127.0.0.1 --port 5173 --strictPort ;;
  check) exec pnpm check ;;
  trial) exec node --experimental-strip-types "$script_dir/pixelate-trial.mjs" ;;
esac
