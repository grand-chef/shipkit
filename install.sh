#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
ShipKit — installateur

Usage :
  install.sh --source DIR --home DIR [--force]
  install.sh --archive TAR --sha256 FICHIER --home DIR [--force]
  install.sh --version V [--home DIR] [--force]

  --source DIR      Arborescence locale à installer (développement/tests).
  --archive TAR     Archive .tar.gz vérifiée puis installée.
  --sha256 FICHIER  Empreinte attendue de l'archive (sortie de shasum -a 256).
  --version V       Télécharge la release V depuis SHIPKIT_REPO (défaut : grand-chef/shipkit).
  --home DIR        Répertoire HOME cible (défaut : $HOME).
  --force           Écrase les fichiers déjà présents.

  Sans argument     Installe la version épinglée du bootstrap (voir DEFAULT_VERSION).
EOF
}

die() { printf 'shipkit: %s\n' "$*" >&2; exit 1; }

HOME_DIR="$HOME"
SOURCE_DIR=""
ARCHIVE=""
SHA256_FILE=""
VERSION_ARG=""
FORCE=0

# Version du tag qui sert ce bootstrap : c'est celle installée par `curl | bash`.
# À mettre à jour à chaque release avant de tagguer.
DEFAULT_VERSION="1.0.0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)  SOURCE_DIR="${2:?--source nécessite une valeur}"; shift 2 ;;
    --archive) ARCHIVE="${2:?--archive nécessite une valeur}"; shift 2 ;;
    --sha256)  SHA256_FILE="${2:?--sha256 nécessite une valeur}"; shift 2 ;;
    --version) VERSION_ARG="${2:?--version nécessite une valeur}"; shift 2 ;;
    --home)    HOME_DIR="${2:?--home nécessite une valeur}"; shift 2 ;;
    --force)   FORCE=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "argument inconnu : $1" ;;
  esac
done

# Sans argument, le bootstrap installe la release épinglée du tag qui l'a servi.
[[ -n "$SOURCE_DIR$ARCHIVE$VERSION_ARG" ]] || VERSION_ARG="$DEFAULT_VERSION"
[[ -n "${HOME_DIR:-}" ]] || die "--home ne peut pas être vide"

# Une seule source à la fois.
MODE_COUNT=0
[[ -n "$SOURCE_DIR" ]] && MODE_COUNT=$((MODE_COUNT + 1))
[[ -n "$ARCHIVE" ]] && MODE_COUNT=$((MODE_COUNT + 1))
[[ -n "$VERSION_ARG" ]] && MODE_COUNT=$((MODE_COUNT + 1))
[[ "$MODE_COUNT" -eq 1 ]] || die "choisir exactement une source : --source, --archive ou --version"

sha256_of() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    die "ni shasum ni sha256sum disponible"
  fi
}

WORK=""
cleanup() { if [[ -n "$WORK" && -d "$WORK" ]]; then rm -rf "$WORK"; fi; }
trap cleanup EXIT

if [[ -n "$VERSION_ARG" ]]; then
  REPO="${SHIPKIT_REPO:-grand-chef/shipkit}"
  BASE_URL="https://github.com/$REPO/releases/download/v$VERSION_ARG"
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/shipkit-download.XXXXXX")"
  ARCHIVE="$WORK/shipkit-$VERSION_ARG.tar.gz"
  SHA256_FILE="$WORK/shipkit-$VERSION_ARG.tar.gz.sha256"
  printf 'Téléchargement de %s\n' "$BASE_URL/shipkit-$VERSION_ARG.tar.gz"
  curl -fsSL "$BASE_URL/shipkit-$VERSION_ARG.tar.gz" -o "$ARCHIVE"
  curl -fsSL "$BASE_URL/shipkit-$VERSION_ARG.tar.gz.sha256" -o "$SHA256_FILE"
fi

if [[ -n "$ARCHIVE" ]]; then
  [[ -f "$ARCHIVE" ]] || die "archive introuvable : $ARCHIVE"
  [[ -n "$SHA256_FILE" && -f "$SHA256_FILE" ]] || die "--sha256 est obligatoire avec --archive"
  EXPECTED="$(awk 'NR==1 {print $1}' "$SHA256_FILE" | tr -d '[:space:]')"
  ACTUAL="$(sha256_of "$ARCHIVE")"
  [[ "$ACTUAL" == "$EXPECTED" ]] || die "checksum invalide (attendu $EXPECTED, obtenu $ACTUAL)"
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/shipkit-extract.XXXXXX")"
  tar -xzf "$ARCHIVE" -C "$WORK"
  SOURCE_DIR="$WORK"
fi

[[ -d "$SOURCE_DIR" ]] || die "source introuvable : $SOURCE_DIR"
[[ -f "$SOURCE_DIR/VERSION" ]] || die "VERSION absent de la source"

VERSION_VALUE="$(tr -d '[:space:]' < "$SOURCE_DIR/VERSION")"
TARGET_COMMANDS="$HOME_DIR/.config/opencode/commands"
TARGET_DATA="$HOME_DIR/.local/share/shipkit"

copy_one() {
  local src="$1" dst="$2"
  if [[ -e "$dst" && "$FORCE" -eq 0 ]]; then
    printf '  ignoré (existe déjà) : %s\n' "$dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
}

mkdir -p "$TARGET_COMMANDS" "$TARGET_DATA"

printf 'Installation des commandes OpenCode dans %s\n' "$TARGET_COMMANDS"
shopt -s nullglob
for src_file in "$SOURCE_DIR"/commands/*; do
  [[ -f "$src_file" ]] || continue
  copy_one "$src_file" "$TARGET_COMMANDS/$(basename "$src_file")"
done
shopt -u nullglob

printf 'Installation des données dans %s\n' "$TARGET_DATA"
while IFS= read -r -d '' rel; do
  copy_one "$SOURCE_DIR/$rel" "$TARGET_DATA/$rel"
done < <(
  cd "$SOURCE_DIR"
  find . -type f \
    ! -path './commands/*' \
    ! -path './tests/*' \
    ! -path './docs/*' \
    ! -name 'install.sh' \
    ! -name 'README.md' \
    -print0
)

printf 'ShipKit %s installé dans %s\n' "$VERSION_VALUE" "$HOME_DIR"
