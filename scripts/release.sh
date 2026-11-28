#!/usr/bin/env bash
set -euo pipefail

# Construit les artefacts de release : une archive figée et son empreinte.
# Aucun fichier de développement (tests, docs, node_modules, secrets) n'y entre.

usage() {
  cat <<'EOF'
ShipKit — build de release

Usage : release.sh --out DIR [--version V]

  --out DIR      Dossier de destination des artefacts.
  --version V    Version à publier (défaut : contenu de VERSION).

Produit :
  DIR/shipkit-V.tar.gz
  DIR/shipkit-V.tar.gz.sha256
EOF
}

die() { printf 'shipkit release: %s\n' "$*" >&2; exit 1; }

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR=""
VERSION_ARG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out)     OUT_DIR="${2:?--out nécessite une valeur}"; shift 2 ;;
    --version) VERSION_ARG="${2:?--version nécessite une valeur}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) die "argument inconnu : $1" ;;
  esac
done

VERSION="${VERSION_ARG:-$(tr -d '[:space:]' < "$ROOT/VERSION")}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version invalide : $VERSION"
[[ -n "$OUT_DIR" ]] || die "--out est obligatoire"
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

# Liste figée : toute ajoute doit être décidée dans le plan et le test.
FILES=(
  "CHANGELOG.md"
  "LICENSE"
  "VERSION"
  "commands/init-shipkit.md"
  "commands/ship.md"
  "commands/steward.md"
  "package-lock.json"
  "package.json"
  "prompts/review.md"
  "schema/policy.schema.json"
  "src/decide.js"
  "src/evaluate.js"
  "src/models.js"
  "src/run-model.sh"
  "templates/.github/workflows/shipkit-approvals.yml"
  "templates/.github/workflows/shipkit-review.yml"
  "templates/.shipkit/steward.md"
  "templates/shipkit.yml"
  "uninstall.sh"
)

for file in "${FILES[@]}"; do
  [[ -f "$ROOT/$file" ]] || die "fichier de release absent : $file"
done

ARCHIVE="$OUT_DIR/shipkit-$VERSION.tar.gz"
SHA_FILE="$ARCHIVE.sha256"

# Les writers Node fixent owner, mode, mtime et la compression : l'archive est
# identique sur macOS et Linux, indépendamment des versions de tar et gzip.
node "$ROOT/scripts/tar.js" "$ROOT" "${FILES[@]}" | node "$ROOT/scripts/gzip.js" > "$ARCHIVE"

if command -v shasum >/dev/null 2>&1; then
  HASH="$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')"
else
  HASH="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
fi
printf '%s  %s\n' "$HASH" "$(basename "$ARCHIVE")" > "$SHA_FILE"

printf 'Release shipkit %s prête :\n  %s\n  %s\n' "$VERSION" "$ARCHIVE" "$SHA_FILE"
