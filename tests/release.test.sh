#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/shipkit-release.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

RELEASE="$ROOT/scripts/release.sh"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"

fail() { printf 'FAIL %s: %s\n' "${CASE:-init}" "$*" >&2; exit 1; }
ok() { printf 'ok   %s\n' "$*"; }

sha256_of() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    sha256sum "$1" | awk '{print $1}'
  fi
}

CASE=prerequis
for rel in scripts/release.sh CHANGELOG.md LICENSE .gitignore README.md; do
  [[ -f "$ROOT/$rel" ]] || fail "fichier absent : $rel"
done
ok "fichiers de release présents"

# ---------------------------------------------------------------------------
CASE=artefacts-release
DIST1="$TMP/dist1"
bash "$RELEASE" --out "$DIST1"

ARCHIVE="$DIST1/shipkit-$VERSION.tar.gz"
SHA_FILE="$ARCHIVE.sha256"
[[ -f "$ARCHIVE" ]] || fail "archive absente : $ARCHIVE"
[[ -f "$SHA_FILE" ]] || fail "checksum absent : $SHA_FILE"

EXPECTED_HASH="$(awk 'NR==1 {print $1}' "$SHA_FILE" | tr -d '[:space:]')"
[[ "$EXPECTED_HASH" =~ ^[0-9a-f]{64}$ ]] || fail "format de checksum invalide : $EXPECTED_HASH"
ACTUAL_HASH="$(sha256_of "$ARCHIVE")"
[[ "$ACTUAL_HASH" == "$EXPECTED_HASH" ]] || fail "checksum erroné (attendu $EXPECTED_HASH, obtenu $ACTUAL_HASH)"
ok "archive et checksum cohérents"

# ---------------------------------------------------------------------------
CASE=sha-relatif
NAME_FIELD="$(awk 'NR==1 {print $2}' "$SHA_FILE")"
[[ "$NAME_FIELD" == "shipkit-$VERSION.tar.gz" ]] || fail "empreinte : nom de fichier inattendu : $NAME_FIELD"
if grep -Fq -- "$ROOT" "$SHA_FILE"; then
  fail "empreinte : chemin absolu local présent"
fi
if grep -Eq '[[:space:]]/' "$SHA_FILE"; then
  fail "empreinte : chemin absolu présent"
fi
ok "empreinte : nom relatif, aucun chemin local"

# Liste de fichiers figée : toute ajoute doit être décidée dans le plan.
EXPECTED_LIST="$TMP/expected.txt"
cat > "$EXPECTED_LIST" <<'LIST'
CHANGELOG.md
LICENSE
VERSION
commands/init-shipkit.md
commands/ship.md
commands/steward.md
package-lock.json
package.json
prompts/review.md
schema/policy.schema.json
src/decide.js
src/evaluate.js
src/models.js
src/run-model.sh
templates/.github/workflows/shipkit-approvals.yml
templates/.github/workflows/shipkit-review.yml
templates/.shipkit/steward.md
templates/shipkit.yml
uninstall.sh
LIST
ACTUAL_LIST="$TMP/actual.txt"
tar -tzf "$ARCHIVE" | LC_ALL=C sort > "$ACTUAL_LIST"
diff -u "$EXPECTED_LIST" "$ACTUAL_LIST" || fail "contenu de l'archive inattendu"

if grep -Eq '(^|/)(node_modules|\.git|tests|docs|dist)(/|$)' "$ACTUAL_LIST"; then
  fail "fichiers de développement présents dans l'archive"
fi
if grep -Eiq 'secret|\.env|credential|token' "$ACTUAL_LIST"; then
  fail "fichier sensible potentiel dans l'archive"
fi
ok "contenu de l'archive figé et sans artefacts de développement"

EXTRACT="$TMP/extract"
mkdir -p "$EXTRACT"
tar -xzf "$ARCHIVE" -C "$EXTRACT"
[[ "$(tr -d '[:space:]' < "$EXTRACT/VERSION")" == "$VERSION" ]] || fail "VERSION de l'archive incohérent"
ok "VERSION de l'archive : $VERSION"

DIST2="$TMP/dist2"
bash "$RELEASE" --out "$DIST2"
HASH2="$(awk 'NR==1 {print $1}' "$DIST2/shipkit-$VERSION.tar.gz.sha256" | tr -d '[:space:]')"
[[ "$HASH2" == "$EXPECTED_HASH" ]] || fail "build non reproductible : $HASH2 != $EXPECTED_HASH"
ok "build reproductible"

# ---------------------------------------------------------------------------
CASE=changelog-version
CHANGELOG="$(cat "$ROOT/CHANGELOG.md")"
for token in '1.0.0' '1.0.1' 'observe' 'SHA256'; do
  grep -Fq "$token" "$ROOT/CHANGELOG.md" || fail "CHANGELOG : « $token » absent"
done
ok "CHANGELOG documente la 1.0.0 et la 1.0.1"

# ---------------------------------------------------------------------------
CASE=licence-mit
grep -Fq 'MIT License' "$ROOT/LICENSE" || fail "LICENSE : titre MIT absent"
grep -Eq 'Copyright \(c\) 2026' "$ROOT/LICENSE" || fail "LICENSE : copyright absent"
grep -Fq 'Permission is hereby granted' "$ROOT/LICENSE" || fail "LICENSE : clause de permission absente"
ok "licence MIT présente"

# ---------------------------------------------------------------------------
CASE=readme-release
for token in \
  'https://raw.githubusercontent.com/grand-chef/shipkit/v1.0.1/install.sh' \
  'SHIPKIT_REPO=grand-chef/shipkit' \
  '--version 1.0.1' \
  'scripts/release.sh' \
  'sha256'; do
  grep -Fq -- "$token" "$ROOT/README.md" || fail "README : « $token » absent"
done
ok "README : URL épinglée, dépôt et commandes de release"

# ---------------------------------------------------------------------------
CASE=gitignore-artefacts
for token in 'node_modules/' 'dist/'; do
  grep -Fq "$token" "$ROOT/.gitignore" || fail ".gitignore : « $token » absent"
done
ok ".gitignore couvre les dépendances et artefacts"

printf '\nTous les tests de release passent.\n'
