#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
ShipKit — désinstallateur

Usage : uninstall.sh [--home DIR]

Supprime uniquement les fichiers installés par ShipKit :
  $HOME/.config/opencode/commands/{ship,steward,init-shipkit}.md
  $HOME/.local/share/shipkit/
EOF
}

die() { printf 'shipkit: %s\n' "$*" >&2; exit 1; }

HOME_DIR="$HOME"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --home) HOME_DIR="${2:?--home nécessite une valeur}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) die "argument inconnu : $1" ;;
  esac
done

[[ -n "$HOME_DIR" ]] || die "--home ne peut pas être vide"

TARGET_COMMANDS="$HOME_DIR/.config/opencode/commands"
TARGET_DATA="$HOME_DIR/.local/share/shipkit"

removed=0
for name in ship.md steward.md init-shipkit.md; do
  if [[ -f "$TARGET_COMMANDS/$name" ]]; then
    rm -f "$TARGET_COMMANDS/$name"
    printf 'supprimé : %s\n' "$TARGET_COMMANDS/$name"
    removed=$((removed + 1))
  fi
done

if [[ -d "$TARGET_DATA" ]]; then
  rm -rf "$TARGET_DATA"
  printf 'supprimé : %s\n' "$TARGET_DATA"
  removed=$((removed + 1))
fi

if [[ "$removed" -eq 0 ]]; then
  printf 'Rien à désinstaller dans %s\n' "$HOME_DIR"
else
  printf 'ShipKit désinstallé de %s\n' "$HOME_DIR"
fi
