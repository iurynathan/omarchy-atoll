#!/usr/bin/env bash
# Development helper only: syncs a local checkout into ~/.config/omarchy/plugins
# when testing unpublished changes. End users install via `omarchy plugin add`.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
FORCE=false
for arg in "$@"; do
  case "$arg" in
    --help|-h)
      echo "Usage: ./scripts/dev-sync.sh [--force] — sync local shell-plugin/ for development."
      exit 0
      ;;
    --force) FORCE=true ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done
for tool in omarchy omarchy-shell rsync; do
  command -v "$tool" >/dev/null || { echo "Required command missing: $tool" >&2; exit 1; }
done
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
PLUGIN_DIR="$CONFIG_HOME/omarchy/plugins/iurynathan.island-settings"
if [[ -e "$PLUGIN_DIR/.git" && "$FORCE" != true ]]; then
  echo "Plugin at $PLUGIN_DIR is managed by Omarchy git. Use 'omarchy plugin update iurynathan.island-settings' (or remove it before dev-sync)." >&2
  exit 1
fi
omarchy plugin validate "$HERE"
mkdir -p "$PLUGIN_DIR/shell-plugin" "$CONFIG_HOME/linux-island"
# Same layout as an `omarchy plugin add` checkout: the root manifest points
# into shell-plugin/. Anything else in the folder is stale and removed.
rsync -a --delete "$HERE/shell-plugin/" "$PLUGIN_DIR/shell-plugin/"
cp "$HERE/manifest.json" "$PLUGIN_DIR/manifest.json"
find "$PLUGIN_DIR" -mindepth 1 -maxdepth 1 ! -name .git ! -name shell-plugin ! -name manifest.json -exec rm -rf -- {} +
omarchy plugin validate "$PLUGIN_DIR"
omarchy restart shell
echo "Synced local checkout into $PLUGIN_DIR."
